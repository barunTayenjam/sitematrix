<?php
/**
 * Fast, persistent tag-link audit of the local WordPress site.
 * Run: ./matrix wp gz eval-file /var/www/html/tag-link-audit/scan.php
 * Progress is checkpointed in scan-progress.json; rows are appended to tag-links-fast.csv.
 */

$dir = '/var/www/html/tag-link-audit';
$progressPath = $dir . '/scan-progress.json';
$csvPath = $dir . '/tag-links-fast.csv';
$localBase = rtrim(home_url(), '/');

$processed = [];
if (is_file($progressPath)) {
    $decoded = json_decode((string) file_get_contents($progressPath), true);
    if (is_array($decoded)) {
        $processed = array_fill_keys(array_map('intval', $decoded), true);
    }
}

$newCsv = !is_file($csvPath);
$handle = fopen($csvPath, 'a');
if ($newCsv) {
    fputcsv($handle, ['source_url', 'tag_url', 'anchor_text', 'context', 'container_classes']);
}

function audit_normalize_url(string $raw, string $localBase): string {
    $parts = parse_url($raw);
    if (!is_array($parts) || empty($parts['path'])) {
        return $raw;
    }
    $host = strtolower($parts['host'] ?? '');
    $localHost = strtolower(parse_url($localBase, PHP_URL_HOST) ?: '');
    if ($host !== '' && $host !== $localHost && !preg_match('#(^|\.)grazitti\.com$#i', $host)) {
        return $raw;
    }
    return $localBase . $parts['path'] . (isset($parts['query']) ? '?' . $parts['query'] : '');
}

function audit_extract_links(string $html, string $sourceUrl, string $localBase): array {
    $rows = [];
    if (preg_match_all('#<a\b[^>]*href\s*=\s*(["\'])(.*?)\1[^>]*>(.*?)</a>#is', $html, $matches, PREG_SET_ORDER)) {
        foreach ($matches as $m) {
            $href = html_entity_decode($m[2], ENT_QUOTES, 'UTF-8');
            $parts = parse_url($href);
            if (!is_array($parts) || empty($parts['path']) || !preg_match('#/tag/[^/]+/?$#', $parts['path'])) {
                continue;
            }
            $host = strtolower($parts['host'] ?? '');
            $localHost = strtolower(parse_url($localBase, PHP_URL_HOST) ?: '');
            if ($host !== '' && $host !== $localHost && !preg_match('#(^|\.)grazitti\.com$#i', $host)) {
                continue;
            }
            $anchor = trim(strip_tags($m[3]));
            $anchor = preg_replace('/\s+/', ' ', $anchor);
            $rows[] = [
                'source_url' => $sourceUrl,
                'tag_url' => audit_normalize_url($href, $localBase),
                'anchor_text' => substr($anchor, 0, 160),
                'context' => 'content-inline',
                'container_classes' => 'nt-blog-main-content',
            ];
        }
    }
    return $rows;
}

$ids = get_posts([
    'post_type' => ['post', 'page', 'resource', 'jobs'],
    'post_status' => 'publish',
    'posts_per_page' => -1,
    'fields' => 'ids',
    'no_found_rows' => true,
]);

$added = 0;
$scanned = 0;
$errors = 0;
$batch = 0;
foreach ($ids as $id) {
    $id = (int) $id;
    if (isset($processed[$id])) {
        continue;
    }
    try {
        $post = get_post($id);
        if (!$post) {
            $processed[$id] = true;
            continue;
        }
        $GLOBALS['post'] = $post;
        setup_postdata($post);
        ob_start();
        $html = apply_filters('the_content', $post->post_content);
        ob_end_clean();
        $sourceUrl = get_permalink($id);
        foreach (audit_extract_links((string) $html, $sourceUrl, $localBase) as $row) {
            fputcsv($handle, $row);
            $added++;
        }
        $processed[$id] = true;
        $scanned++;
        $batch++;
        if ($batch >= 50) {
            file_put_contents($progressPath, json_encode(array_keys($processed)));
            $batch = 0;
        }
    } catch (Throwable $e) {
        $errors++;
    }
}
file_put_contents($progressPath, json_encode(array_keys($processed)));
fclose($handle);

printf("processed=%d new_scanned=%d rows_added=%d errors=%d total_ids=%d csv=%s\n",
    count($processed), $scanned, $added, $errors, count($ids), $csvPath);
