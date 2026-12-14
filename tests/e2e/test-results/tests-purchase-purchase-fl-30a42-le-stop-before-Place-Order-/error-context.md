# Instructions

- Following Playwright test failed.
- Explain why, be concise, respect Playwright best practices.
- Provide a snippet of code with the fix, if possible.

# Test info

- Name: tests/purchase.spec.js >> purchase flow >> add variation to cart + checkout visible (stop before Place Order)
- Location: tests/purchase.spec.js:4:3

# Error details

```
Error: expect(locator).toContainText(expected) failed

Locator: locator('body')
Timeout: 5000ms
- Expected substring  -   1
+ Received string     + 383

- Custom Connector
+
+
+ 	
+
+
+ 					
+
+ 	
+ 		
+ 			Let Team Grazitti walk you through our Alteryx Connectors. Talk to an Expert!		
+         
+             
+             	                
+ 		    	
+ 		        	
+ 		    	
+
+ 		    	Home
+ Connectors
+  Resources
+
+ 	Blog
+ 	Use Cases
+ 	Videos
+ 	Infographics
+ 	E-Books
+ 	Webinar
+
+
+  Partner
+
+ 	Alteryx Reseller
+
+
+ Help
+ FAQ
+ Cart
+ (Untitled)
+ Login
+
+ 	Sign In
+ 	Register
+
+
+             
+         
+     
+ 	
+ 				
+ 				
+ 					
+ 						
+ 					        Connect Alteryx with more Platforms
+ 					    
+ 					    
+ 					
+ 				
+ 			
+ 			
+ 		
+ 		
+
+ 	
+ 		Cart	
+
+ 	
+ 	
+ 		
+ 	
+ 		Your cart is currently empty.	
+ 	
+ 		
+ 			Return to shop		
+ 	
+
+ 	
+
+ 	
+ 		
+ 	
+
+ 	
+
+ 	
+     
+         
+                             
+                 
+     
+         Watch Grazitti's Alteryx Connectors in Action
+         Learn more by signing up for a personalized demo.
+     
+     
+         REQUEST A DEMOPlease wait for sometime, before applying for another trial.
+      
+     
+
+                       
+             
+             	
+             		
+     		        	© 2026 Grazitti Interactive. All rights reserved.
+     		        	
+     		        		Sitemap
+     		        		Privacy Policy
+     		        		 EULA
+     		        		 Terms and Conditions
+     		        	
+     	            
+                 
+             
+         
+         
+         
+ 		
+ 			
+ 				
+ 					
+ 					
+                     
+                     
+                     
+                     
+ 				
+ 			
+ 		
+     
+     
+
+
+
+
+
+
+
+     
+
+
+     
+         
+             
+                 ×
+             
+             
+                 
+                 Thank you for requesting a demo!
+                 
+                 Our technical team will get in touch with you shortly.
+              
+         
+     
+
+
+
+
+     
+         
+             
+                 
+                     
+                         ×
+                         Request A Demo
+                     
+                     *Name **Email Address **Job Title**Phone Number*Company Name **Industry*Select Industry*Agriculture Travel, Recreation and Leisure Telecommunications Hi-Tech Services Real Estate & Construction Manufacturing    Healthcare, Pharmaceuticals & Biotech BFSI Energy & Utilities Education Consumer Services Business Services Retail & Ecommerce Media & Entertainment Other *Country *Select...AbkhaziaAfghanistanAlbaniaAlgeriaAndorraAngolaAntigua and BarbudaArgentinaArmeniaAustraliaAustriaAzerbaijanBahamasBahrainBangladeshBarbadosBelarusBelgiumBelizeBeninBhutanBoliviaBosnia and HerzegovinaBotswanaBrazilBruneiBulgariaBurkina FasoBurmaBurundiCÃ´te d'IvoireCambodiaCameroonCanadaCape VerdeCentral African RepublicChadChileChinaColombiaComorosCongoCook IslandsCosta RicaCroatiaCubaCyprusCzech RepublicDenmarkDjiboutiDominicaDominican RepublicEast TimorEcuadorEgyptEl SalvadorEquatorial GuineaEritreaEstoniaEthiopiaFijiFinlandFranceGabonGambiaGeorgiaGermanyGhanaGreeceGrenadaGuatemalaGuineaGuinea-BissauGuyanaHaitiHondurasHungaryIcelandIndiaIndonesiaIranIraqIrelandIsraelItalyIvory CoastJamaicaJapanJordanKazakhstanKenyaKiribatiKorea, NorthKorea, SouthKosovoKuwaitKyrgyzstanLaosLatviaLebanonLesothoLiberiaLibyaLiechtensteinLithuaniaLuxembourgMacedoniaMadagascarMalawiMalaysiaMaldivesMaliMaltaMarshall IslandsMauritaniaMauritiusMexicoMicronesiaMoldovaMonacoMongoliaMontenegroMoroccoMozambiqueMyanmar / BurmaNagorno-KarabakhNamibiaNauruNepalNetherlandsNew ZealandNicaraguaNigerNigeriaNiueNorthern CyprusNorwayOmanPakistanPalauPalestinePanamaPapua New GuineaParaguayPeruPhilippinesPolandPortugalQatarRomaniaRussiaRwandaSÃ£o TomÃ© and PrÃ­ncipeSahrawi Arab Democratic RepublicSaint Kitts and NevisSaint LuciaSaint Vincent and the GrenadinesSamoaSan MarinoSaudi ArabiaSenegalSerbiaSeychellesSierra LeoneSingaporeSlovakiaSloveniaSolomon IslandsSomaliaSomalilandSouth AfricaSouth OssetiaSpainSri LankaSudanSurinameSwazilandSwedenSwitzerlandSyriaTaiwanTajikistanTanzaniaThailandTimor-Leste / East TimorTogoTongaTrinidad and TobagoTunisiaTurkeyTurkmenistanTuvaluUgandaUkraineUnited Arab EmiratesUnited KingdomUnited StatesUruguayUzbekistanVanuatuVatican CityVenezuelaVietnamYemenZambiaZimbabwe*Message*** Check here to indicate that you have read and agree to the terms of the End User License Agreement.**I understand and agree that the information submitted in this form will be transmitted to, stored and processed by Grazitti Interactive, in accordance with their Privacy Policy.Submit
+                     
+                 
+             
+         
+     
+
+
+
+   
+     
+
+       
+       
+         Get In Touch
+         ×
+       
+
+       
+       
+         
+ ******Select Industry*Agriculture Travel, Recreation and Leisure Telecommunications Hi-Tech Services Real Estate & Construction Manufacturing    Healthcare, Pharmaceuticals & Biotech BFSI Energy & Utilities Education Consumer Services Business Services Retail & Ecommerce Media & Entertainment Other *Country*AbkhaziaAfghanistanAlbaniaAlgeriaAndorraAngolaAntigua and BarbudaArgentinaArmeniaAustraliaAustriaAzerbaijanBahamasBahrainBangladeshBarbadosBelarusBelgiumBelizeBeninBhutanBoliviaBosnia and HerzegovinaBotswanaBrazilBruneiBulgariaBurkina FasoBurmaBurundiCÃ´te d'IvoireCambodiaCameroonCanadaCape VerdeCentral African RepublicChadChileChinaColombiaComorosCongoCook IslandsCosta RicaCroatiaCubaCyprusCzech RepublicDenmarkDjiboutiDominicaDominican RepublicEast TimorEcuadorEgyptEl SalvadorEquatorial GuineaEritreaEstoniaEthiopiaFijiFinlandFranceGabonGambiaGeorgiaGermanyGhanaGreeceGrenadaGuatemalaGuineaGuinea-BissauGuyanaHaitiHondurasHungaryIcelandIndiaIndonesiaIranIraqIrelandIsraelItalyIvory CoastJamaicaJapanJordanKazakhstanKenyaKiribatiKorea, NorthKorea, SouthKosovoKuwaitKyrgyzstanLaosLatviaLebanonLesothoLiberiaLibyaLiechtensteinLithuaniaLuxembourgMacedoniaMadagascarMalawiMalaysiaMaldivesMaliMaltaMarshall IslandsMauritaniaMauritiusMexicoMicronesiaMoldovaMonacoMongoliaMontenegroMoroccoMozambiqueMyanmar / BurmaNagorno-KarabakhNamibiaNauruNepalNetherlandsNew ZealandNicaraguaNigerNigeriaNiueNorthern CyprusNorwayOmanPakistanPalauPalestinePanamaPapua New GuineaParaguayPeruPhilippinesPolandPortugalQatarRomaniaRussiaRwandaSÃ£o TomÃ© and PrÃ­ncipeSahrawi Arab Democratic RepublicSaint Kitts and NevisSaint LuciaSaint Vincent and the GrenadinesSamoaSan MarinoSaudi ArabiaSenegalSerbiaSeychellesSierra LeoneSingaporeSlovakiaSloveniaSolomon IslandsSomaliaSomalilandSouth AfricaSouth OssetiaSpainSri LankaSudanSurinameSwazilandSwedenSwitzerlandSyriaTaiwanTajikistanTanzaniaThailandTimor-Leste / East TimorTogoTongaTrinidad and TobagoTunisiaTurkeyTurkmenistanTuvaluUgandaUkraineUnited Arab EmiratesUnited KingdomUnited StatesUruguayUzbekistanVanuatuVatican CityVenezuelaVietnamYemenZambiaZimbabwe**I understand and agree that the information submitted in this form will be transmitted to, stored and processed by Grazitti Interactive, in accordance with their Privacy Policy.Submit
+
+         
+             
+             Thanks for your interest!
+             
+             Our team will get in touch with you shortly.
+         
+       
+
+       
+       
+         Close
+       
+
+     
+   
+
+
+     
+     
+       
+       
+       
+         
+       
+
+           
+       
+     
+   
+
+
+
+
+ By continuing to use our website, you consent to the use of cookies. Please refer our cookie policy for more details. Got it!Privacy & Cookies Policy
+   
+ 	
+ 		  
+ 			
+ 			Close
+ 		  
+ 		  
+ 			
+ 	
+ 		
+ 			
+ 				Privacy Overview				
+ 					This website uses cookies to improve your experience while you navigate through the website. Out of these cookies, the cookies that are categorized as necessary are stored on your browser as they are essential for the working of basic functionalities...
+ 				
+ 							
+ 		
+ 		
+ 												
+ 						
+ 							
+ 								Necessary							
+ 																						
+ 									
+ 									Necessary
+ 								
+ 								Always Enabled
+ 													
+ 						
+ 							
+ 								
+ 									Necessary cookies are absolutely essential for the website to function properly. This category only includes cookies that ensures basic functionalities and security features of the website. These cookies do not store any personal information.								
+ 							
+ 						
+ 					
+ 																	
+ 						
+ 							
+ 								Non-necessary							
+ 																						
+ 									
+ 									Non-necessary
+ 								
+ 													
+ 						
+ 							
+ 								
+ 									Any cookies that may not be particularly necessary for the website to function and is used specifically to collect user personal data via analytics, ads, other embedded contents are termed as non-necessary cookies. It is mandatory to procure user consent prior to running these cookies on your website.								
+ 							
+ 						
+ 					
+ 										
+ 	
+
+ 		  
+ 		  
+ 			
+ 				
+ 					
+ 						
+ 						
+ 															SAVE & ACCEPT
+ 													
+ 						
+ 					
+ 				
+ 			
+ 		
+ 	
+   
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+
+ Notifications

Call log:
  - Expect "toContainText" locator('body') with timeout 5000ms
  - waiting for locator('body')
    14 × locator resolved to <body class="wp-singular page-template-default page page-id-6 wp-custom-logo wp-theme-alteryx theme-alteryx kc-css-system woocommerce-cart woocommerce-page woocommerce-js no-sidebar woocommerce-active">…</body>
       - unexpected value "

	


					

	
		
			Let Team Grazitti walk you through our Alteryx Connectors. Talk to an Expert!		
        
            
            	                
		    	
		        	
		    	

		    	Home
Connectors
 Resources

	Blog
	Use Cases
	Videos
	Infographics
	E-Books
	Webinar


 Partner

	Alteryx Reseller


Help
FAQ
Cart
(Untitled)
Login

	Sign In
	Register


            
        
    
	
				
				
					
						
					        Connect Alteryx with more Platforms
					    
					    
					
				
			
			
		
		

	
		Cart	

	
	
		
	
		Your cart is currently empty.	
	
		
			Return to shop		
	

	

	
		
	

	

	
    
        
                            
                
    
        Watch Grazitti's Alteryx Connectors in Action
        Learn more by signing up for a personalized demo.
    
    
        REQUEST A DEMOPlease wait for sometime, before applying for another trial.
     
    

                      
            
            	
            		
    		        	© 2026 Grazitti Interactive. All rights reserved.
    		        	
    		        		Sitemap
    		        		Privacy Policy
    		        		 EULA
    		        		 Terms and Conditions
    		        	
    	            
                
            
        
        
        
		
			
				
					
					
                    
                    
                    
                    
				
			
		
    
    







    


    
        
            
                ×
            
            
                
                Thank you for requesting a demo!
                
                Our technical team will get in touch with you shortly.
             
        
    




    
        
            
                
                    
                        ×
                        Request A Demo
                    
                    *Name **Email Address **Job Title**Phone Number*Company Name **Industry*Select Industry*Agriculture Travel, Recreation and Leisure Telecommunications Hi-Tech Services Real Estate & Construction Manufacturing    Healthcare, Pharmaceuticals & Biotech BFSI Energy & Utilities Education Consumer Services Business Services Retail & Ecommerce Media & Entertainment Other *Country *Select...AbkhaziaAfghanistanAlbaniaAlgeriaAndorraAngolaAntigua and BarbudaArgentinaArmeniaAustraliaAustriaAzerbaijanBahamasBahrainBangladeshBarbadosBelarusBelgiumBelizeBeninBhutanBoliviaBosnia and HerzegovinaBotswanaBrazilBruneiBulgariaBurkina FasoBurmaBurundiCÃ´te d'IvoireCambodiaCameroonCanadaCape VerdeCentral African RepublicChadChileChinaColombiaComorosCongoCook IslandsCosta RicaCroatiaCubaCyprusCzech RepublicDenmarkDjiboutiDominicaDominican RepublicEast TimorEcuadorEgyptEl SalvadorEquatorial GuineaEritreaEstoniaEthiopiaFijiFinlandFranceGabonGambiaGeorgiaGermanyGhanaGreeceGrenadaGuatemalaGuineaGuinea-BissauGuyanaHaitiHondurasHungaryIcelandIndiaIndonesiaIranIraqIrelandIsraelItalyIvory CoastJamaicaJapanJordanKazakhstanKenyaKiribatiKorea, NorthKorea, SouthKosovoKuwaitKyrgyzstanLaosLatviaLebanonLesothoLiberiaLibyaLiechtensteinLithuaniaLuxembourgMacedoniaMadagascarMalawiMalaysiaMaldivesMaliMaltaMarshall IslandsMauritaniaMauritiusMexicoMicronesiaMoldovaMonacoMongoliaMontenegroMoroccoMozambiqueMyanmar / BurmaNagorno-KarabakhNamibiaNauruNepalNetherlandsNew ZealandNicaraguaNigerNigeriaNiueNorthern CyprusNorwayOmanPakistanPalauPalestinePanamaPapua New GuineaParaguayPeruPhilippinesPolandPortugalQatarRomaniaRussiaRwandaSÃ£o TomÃ© and PrÃ­ncipeSahrawi Arab Democratic RepublicSaint Kitts and NevisSaint LuciaSaint Vincent and the GrenadinesSamoaSan MarinoSaudi ArabiaSenegalSerbiaSeychellesSierra LeoneSingaporeSlovakiaSloveniaSolomon IslandsSomaliaSomalilandSouth AfricaSouth OssetiaSpainSri LankaSudanSurinameSwazilandSwedenSwitzerlandSyriaTaiwanTajikistanTanzaniaThailandTimor-Leste / East TimorTogoTongaTrinidad and TobagoTunisiaTurkeyTurkmenistanTuvaluUgandaUkraineUnited Arab EmiratesUnited KingdomUnited StatesUruguayUzbekistanVanuatuVatican CityVenezuelaVietnamYemenZambiaZimbabwe*Message*** Check here to indicate that you have read and agree to the terms of the End User License Agreement.**I understand and agree that the information submitted in this form will be transmitted to, stored and processed by Grazitti Interactive, in accordance with their Privacy Policy.Submit
                    
                
            
        
    



  
    

      
      
        Get In Touch
        ×
      

      
      
        
******Select Industry*Agriculture Travel, Recreation and Leisure Telecommunications Hi-Tech Services Real Estate & Construction Manufacturing    Healthcare, Pharmaceuticals & Biotech BFSI Energy & Utilities Education Consumer Services Business Services Retail & Ecommerce Media & Entertainment Other *Country*AbkhaziaAfghanistanAlbaniaAlgeriaAndorraAngolaAntigua and BarbudaArgentinaArmeniaAustraliaAustriaAzerbaijanBahamasBahrainBangladeshBarbadosBelarusBelgiumBelizeBeninBhutanBoliviaBosnia and HerzegovinaBotswanaBrazilBruneiBulgariaBurkina FasoBurmaBurundiCÃ´te d'IvoireCambodiaCameroonCanadaCape VerdeCentral African RepublicChadChileChinaColombiaComorosCongoCook IslandsCosta RicaCroatiaCubaCyprusCzech RepublicDenmarkDjiboutiDominicaDominican RepublicEast TimorEcuadorEgyptEl SalvadorEquatorial GuineaEritreaEstoniaEthiopiaFijiFinlandFranceGabonGambiaGeorgiaGermanyGhanaGreeceGrenadaGuatemalaGuineaGuinea-BissauGuyanaHaitiHondurasHungaryIcelandIndiaIndonesiaIranIraqIrelandIsraelItalyIvory CoastJamaicaJapanJordanKazakhstanKenyaKiribatiKorea, NorthKorea, SouthKosovoKuwaitKyrgyzstanLaosLatviaLebanonLesothoLiberiaLibyaLiechtensteinLithuaniaLuxembourgMacedoniaMadagascarMalawiMalaysiaMaldivesMaliMaltaMarshall IslandsMauritaniaMauritiusMexicoMicronesiaMoldovaMonacoMongoliaMontenegroMoroccoMozambiqueMyanmar / BurmaNagorno-KarabakhNamibiaNauruNepalNetherlandsNew ZealandNicaraguaNigerNigeriaNiueNorthern CyprusNorwayOmanPakistanPalauPalestinePanamaPapua New GuineaParaguayPeruPhilippinesPolandPortugalQatarRomaniaRussiaRwandaSÃ£o TomÃ© and PrÃ­ncipeSahrawi Arab Democratic RepublicSaint Kitts and NevisSaint LuciaSaint Vincent and the GrenadinesSamoaSan MarinoSaudi ArabiaSenegalSerbiaSeychellesSierra LeoneSingaporeSlovakiaSloveniaSolomon IslandsSomaliaSomalilandSouth AfricaSouth OssetiaSpainSri LankaSudanSurinameSwazilandSwedenSwitzerlandSyriaTaiwanTajikistanTanzaniaThailandTimor-Leste / East TimorTogoTongaTrinidad and TobagoTunisiaTurkeyTurkmenistanTuvaluUgandaUkraineUnited Arab EmiratesUnited KingdomUnited StatesUruguayUzbekistanVanuatuVatican CityVenezuelaVietnamYemenZambiaZimbabwe**I understand and agree that the information submitted in this form will be transmitted to, stored and processed by Grazitti Interactive, in accordance with their Privacy Policy.Submit

        
            
            Thanks for your interest!
            
            Our team will get in touch with you shortly.
        
      

      
      
        Close
      

    
  


    
    
      
      
      
        
      

          
      
    
  




By continuing to use our website, you consent to the use of cookies. Please refer our cookie policy for more details. Got it!Privacy & Cookies Policy
  
	
		  
			
			Close
		  
		  
			
	
		
			
				Privacy Overview				
					This website uses cookies to improve your experience while you navigate through the website. Out of these cookies, the cookies that are categorized as necessary are stored on your browser as they are essential for the working of basic functionalities...
				
							
		
		
												
						
							
								Necessary							
																						
									
									Necessary
								
								Always Enabled
													
						
							
								
									Necessary cookies are absolutely essential for the website to function properly. This category only includes cookies that ensures basic functionalities and security features of the website. These cookies do not store any personal information.								
							
						
					
																	
						
							
								Non-necessary							
																						
									
									Non-necessary
								
													
						
							
								
									Any cookies that may not be particularly necessary for the website to function and is used specifically to collect user personal data via analytics, ads, other embedded contents are termed as non-necessary cookies. It is mandatory to procure user consent prior to running these cookies on your website.								
							
						
					
										
	

		  
		  
			
				
					
						
						
															SAVE & ACCEPT
													
						
					
				
			
		
	
  





























































































Notifications"

```

```yaml
- banner:
  - text: Let Team Grazitti walk you through our Alteryx Connectors.
  - link "Talk to an Expert!":
    - /url: https://alteryxconnectors.grazitti.com/talk-to-expert/
  - navigation:
    - link "Alteryx Connector | Grazitti Interactive":
      - /url: https://192.168.31.207:9213/
      - img "Alteryx Connector | Grazitti Interactive"
    - list:
      - listitem:
        - link "Home":
          - /url: https://192.168.31.207:9213/
      - listitem:
        - link "Connectors":
          - /url: https://192.168.31.207:9213/connector/
      - listitem:
        - link "Resources":
          - /url: https://192.168.31.207:9213/resources/
      - listitem:
        - link "Partner":
          - /url: "#"
      - listitem:
        - link "Help":
          - /url: https://192.168.31.207:9213/help/
      - listitem:
        - link "FAQ":
          - /url: https://192.168.31.207:9213/faq/
      - listitem:
        - link "Cart":
          - /url: https://192.168.31.207:9213/cart/
      - listitem:
        - link "(Untitled)":
          - /url: "#"
      - listitem:
        - link "Login":
          - /url: "#"
- heading "Connect Alteryx with more Platforms" [level=1]
- separator
- main:
  - article:
    - heading "Cart" [level=1]
    - status: Your cart is currently empty.
    - paragraph:
      - link "Return to shop":
        - /url: https://192.168.31.207:9213/connector/
- contentinfo:
  - heading "Watch Grazitti's Alteryx Connectors in Action" [level=2]
  - paragraph: Learn more by signing up for a personalized demo.
  - link "REQUEST A DEMO":
    - /url: "#"
  - paragraph: © 2026 Grazitti Interactive. All rights reserved.
  - list:
    - listitem:
      - link "Sitemap":
        - /url: https://192.168.31.207:9213/sitemap/
    - listitem:
      - link "Privacy Policy":
        - /url: https://www.grazitti.com/legal/privacy-policy/
    - listitem:
      - link "EULA":
        - /url: https://192.168.31.207:9213/wp-content/uploads/2017/05/EULA.pdf
    - listitem:
      - link "Terms and Conditions":
        - /url: https://www.grazitti.com/legal/terms-and-conditions/
  - list:
    - listitem:
      - link "":
        - /url: https://www.facebook.com/grazitti.interactive
    - listitem:
      - link "":
        - /url: https://twitter.com/grazitti
    - listitem:
      - link "":
        - /url: https://www.linkedin.com/company/grazitti-interactive
    - listitem:
      - link "":
        - /url: https://www.youtube.com/user/GrazittiInteractive
    - listitem:
      - link "":
        - /url: https://pinterest.com/grazitti/
    - listitem:
      - link "":
        - /url: https://www.instagram.com/grazitti_interactive/
- text: By continuing to use our website, you consent to the use of cookies. Please refer our
- link "cookie policy":
  - /url: https://www.grazitti.com/cookie-policy/
- text: for more details.
- button "Got it!"
- status
```

# Test source

```ts
  1  | const { test, expect } = require('@playwright/test');
  2  | 
  3  | test.describe('purchase flow', () => {
  4  |   test('add variation to cart + checkout visible (stop before Place Order)', async ({ page }) => {
  5  |     // 1. Add variable product to cart (requires license fields from add-license-keys plugin)
  6  |     await page.goto('/product/custom-connector/', { waitUntil: 'load' });
  7  |     await page.selectOption('select[name="platform_type"]', 'New');
  8  |     await page.fill('input[name="platname-text"]', 'Test Platform');
  9  |     await page.fill('input[name="customer_name"]', 'E2E Tester');
  10 |     await page.fill('input[name="email"]', `e2e-${Date.now()}@example.test`);
  11 |     await page.fill('input[name="contact_number"]', '1234567890');
  12 |     await page.fill('input[name="company"]', 'E2E Test Corp');
  13 |     await page.selectOption('select[name="attribute_type"]', 'Read');
  14 |     await page.click('button.single_add_to_cart_button');
  15 |     await page.waitForLoadState('networkidle');
  16 |     // 2. Cart page shows item
  17 |     await page.goto('/cart/', { waitUntil: 'domcontentloaded' });
> 18 |     await expect(page.locator('body')).toContainText('Custom Connector');
     |                                        ^ Error: expect(locator).toContainText(expected) failed
  19 |     // 3. Checkout page renders with billing + payment gateway
  20 |     await page.goto('/checkout/', { waitUntil: 'domcontentloaded' });
  21 |     await expect(page.locator('#billing_first_name')).toBeVisible();
  22 |     await expect(page.locator('input[name="payment_method"]')).toBeVisible();
  23 |     // assert Place Order button exists — but do NOT click (would fire SMTP/QuickBooks/Marketo)
  24 |     await expect(page.locator('#place_order')).toBeVisible();
  25 |     await page.screenshot({ path: 'reports/checkout-page.png', fullPage: true });
  26 |   });
  27 | 
  28 |   test('license keys endpoint reachable in my-account', async ({ page }) => {
  29 |     await page.goto('/my-account/license-keys/', { waitUntil: 'domcontentloaded' });
  30 |     const body = await page.locator('body').innerText().catch(() => '');
  31 |     expect(body.trim().length).toBeGreaterThan(10);
  32 |   });
  33 | 
  34 |   test('order-received with real completed order 2749 renders', async ({ page }) => {
  35 |     await page.goto('/checkout/order-received/2749/', { waitUntil: 'domcontentloaded' });
  36 |     const body = await page.locator('body').innerText().catch(() => '');
  37 |     expect(body.trim().length).toBeGreaterThan(10);
  38 |   });
  39 | 
  40 |   test('invalid order id 999 returns 500 (documented bug)', async ({ page }) => {
  41 |     const res = await page.goto('/checkout/order-received/999/', { waitUntil: 'domcontentloaded' });
  42 |     expect(res.status()).toBe(500);
  43 |   });
  44 | });
  45 | 
```