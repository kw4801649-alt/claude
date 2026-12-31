"""More county seats, all places that existed in 1066. owner: Name lon lat / ... Wikidata-checked."""
CANDIDATES = """
england: Dover -1.31 51.13/Hastings .57 50.86/Chichester -.78 50.84/Ipswich 1.16 52.06/Wallingford -1.12 51.60/Ilchester -2.68 51.00/Totnes -3.69 50.43/St Albans -.34 51.75/Ely .26 52.40/Thetford .75 52.41/Buckingham -.99 52.00/Malmesbury -2.10 51.58/Barnstaple -4.06 51.08/Southampton -1.40 50.90
mercia: Lichfield -1.83 52.68/Tamworth -1.69 52.63/Stamford -.48 52.65/Evesham -1.95 52.09/Bridgnorth -2.42 52.53
northumbria: Hexham -2.10 54.97/Ripon -1.52 54.14/Beverley -.43 53.84/Kendal -2.75 54.33/Whitby -.61 54.49
scotland: Stirling -3.94 56.12/Perth -3.43 56.40/Elgin -3.32 57.65/Brechin -2.66 56.73/Jedburgh -2.55 55.48/Kirkcudbright -4.05 54.84
gwynedd: Caernarfon -4.27 53.14/Conwy -3.83 53.28
deheubarth: Carmarthen -4.31 51.86/Abergavenny -3.02 51.82
leinster: Wexford -6.46 52.34/Wicklow -6.04 52.98/Armagh -6.65 54.35/Drogheda -6.35 53.72
munster: Ennis -8.98 52.84/Tralee -9.70 52.27/Youghal -7.85 51.95
connacht: Tuam -8.86 53.51/Athlone -7.94 53.42
france: Saint-Denis 2.36 48.94/Compiègne 2.83 49.42/Soissons 3.32 49.38/Laon 3.62 49.56/Dreux 1.37 48.74/Montreuil 1.76 50.46/Provins 3.30 48.56
normandy: Lisieux .23 49.15/Falaise -.20 48.89/Saint-Lô -1.09 49.12/Dieppe 1.08 49.92/Fécamp .38 49.76
brittany: Saint-Malo -2.02 48.65/Dol-de-Bretagne -1.75 48.55/Redon -2.08 47.65/Fougères -1.20 48.35
flanders: Ypres 2.88 50.85/Douai 3.08 50.37/Cambrai 3.23 50.18/Aalst 4.04 50.94/Valenciennes 3.52 50.36
anjou: Chinon .24 47.17/Loudun .08 47.01/Laval -.77 48.07/Loches 1.00 47.13
blois: Provins 3.30 48.56/Épernay 3.96 49.04/Châteaudun 1.33 48.07/Vitry-le-François 4.58 48.73
aquitaine: La Rochelle -1.15 46.16/Bayonne -1.47 43.49/Niort -.46 46.33/Bergerac .48 44.85/Aurillac 2.44 44.93/Brive-la-Gaillarde 1.53 45.16/Mont-de-Marsan -.50 43.89/Tarbes .07 43.23
toulouse: Béziers 3.22 43.34/Uzès 4.42 44.01/Foix 1.61 42.97/Saint-Gilles 4.43 43.68/Perpignan 2.90 42.70/Saint-Gaudens .72 43.11
burgundy: Beaune 4.84 47.02/Avallon 3.91 47.49/Tournus 4.91 46.57/Semur-en-Auxois 4.33 47.49/Cluny 4.66 46.43
germany: Paderborn 8.75 51.72/Hildesheim 9.95 52.15/Osnabrück 8.05 52.28/Minden 8.92 52.29/Halberstadt 11.05 51.90/Merseburg 11.99 51.36/Meissen 13.47 51.16/Naumburg 11.81 51.15/Eichstätt 11.18 48.89/Freising 11.75 48.40/Passau 13.46 48.57/Konstanz 9.18 47.66/Chur 9.53 46.85/Speyer 8.44 49.32/Koblenz 7.59 50.36/Dortmund 7.47 51.51/Soest 8.11 51.57/Nuremberg 11.08 49.45/Ulm 9.99 48.40/Freiburg 7.85 48.00/Toul 5.89 48.68/Namur 4.87 50.47/Luxembourg 6.13 49.61/Deventer 6.16 52.25/Groningen 6.57 53.22/Avignon 4.81 43.95/Valence 4.89 44.93/Aix-en-Provence 5.45 43.53/Nice 7.27 43.70/Lausanne 6.63 46.52/Pavia 9.16 45.19/Genoa 8.93 44.41/Asti 8.21 44.90/Bergamo 9.67 45.69/Brescia 10.22 45.54/Padua 11.88 45.41/Como 9.08 45.81/Parma 10.33 44.80
denmark: Viborg 9.40 56.45/Slagelse 11.35 55.40/Ringsted 11.79 55.44/Hedeby 9.57 54.49
norway: Nidaros 10.40 63.43/Borg 11.11 59.28/Skien 9.61 59.21/Kaupang 10.11 59.04
castile: Nájera -2.73 42.42/Logroño -2.45 42.47/Vitoria -2.67 42.85/Palencia -4.53 42.01/Ávila -4.70 40.66/Vic 2.25 41.93/Urgell 1.46 42.36/Tarragona 1.25 41.12
leon: Astorga -6.05 42.46/Ourense -7.86 42.34/Tui -8.64 42.05/Viseu -7.91 40.66/Lamego -7.81 41.10/Porto -8.61 41.15
sweden: Sigtuna 17.72 59.62/Visby 18.29 57.64/Vadstena 14.89 58.45/Växjö 14.81 56.88/Strängnäs 17.03 59.38
poland: Kalisz 18.09 51.76/Łęczyca 19.20 52.06/Sieradz 18.73 51.60/Czersk 21.23 51.97/Legnica 16.16 51.21/Opole 17.93 50.67/Kołobrzeg 15.58 54.18/Włocławek 19.07 52.65
bohemia: Litoměřice 14.13 50.53/Žatec 13.55 50.33/Znojmo 16.05 48.86
austria: Tulln 16.06 48.33/Linz 14.29 48.31/Leibnitz 15.54 46.78
hungary: Győr 17.63 47.69/Vác 19.13 47.78/Eger 20.38 47.90/Veszprém 17.91 47.09/Nitra 18.09 48.31/Sopron 16.59 47.68/Temesvár 21.23 45.76/Kolozsvár 23.59 46.77/Somogyvár 17.66 46.58
croatia: Zadar 15.23 44.11/Šibenik 15.89 43.73/Sisak 16.37 45.49/Krk 14.57 45.03
duklja: Kotor 18.77 42.42/Trebinje 18.34 42.71/Prizren 20.74 42.21
tuscany: Pisa 10.40 43.72/Siena 11.33 43.32/Modena 10.93 44.65/Reggio Emilia 10.63 44.70/Arezzo 11.88 43.46
papacy: Spoleto 12.74 42.73/Orvieto 12.11 42.72/Viterbo 12.11 42.42/Rimini 12.57 44.06/Ferrara 11.62 44.84/Bologna 11.34 44.49/Terracina 13.25 41.29
apulia: Benevento 14.78 41.13/Capua 14.21 41.11/Amalfi 14.60 40.63/Brindisi 17.94 40.63/Otranto 18.49 40.15/Matera 16.61 40.67/Potenza 15.80 40.64
sicily: Catania 15.09 37.50/Trapani 12.51 38.02/Enna 14.28 37.57/Mazara del Vallo 12.59 37.65
byzantium: Philippopolis 24.75 42.15/Naissus 21.90 43.32/Ioannina 20.85 39.66/Thebes 23.32 38.32/Sparta 22.43 37.07/Mystras 22.37 37.07/Serres 23.55 41.09/Didymoteicho 26.50 41.35/Varna 27.91 43.21/Nicomedia 29.92 40.77/Prusa 29.06 40.19/Abydos 26.41 40.19/Sardis 28.04 38.49/Miletus 27.28 37.53/Laodicea on the Lycus 29.11 37.84/Myra 29.98 36.26/Seleucia 33.93 36.38/Tarsus 34.90 36.92/Germanikeia 36.92 37.58/Neocaesarea 36.95 40.59/Gangra 33.62 40.60/Claudiopolis 31.60 40.74/Tephrike 38.11 39.37/Samosata 38.53 37.55/Famagusta 33.94 35.12/Rethymno 24.48 35.37/Mytilene 26.55 39.10/Rhodes 28.22 36.44
georgia: Ani 43.57 40.51/Akhaltsikhe 42.99 41.64/Poti 41.67 42.15/Telavi 45.47 41.92
armenia: Kars 43.10 40.60/Dvin 44.58 40.00/Kapan 46.41 39.21
shirvan: Ganja 46.36 40.68/Baku 49.87 40.37/Barda 47.13 40.37
kiev: Belgorod Kievsky 30.23 50.38/Vyshhorod 30.50 50.58/Lutsk 25.34 50.75/Terebovlia 25.71 49.30/Przemyśl 22.77 49.78/Peremyshl 22.77 49.78/Toropets 31.64 56.50/Staraya Russa 31.36 57.99/Izborsk 27.86 57.71
chernigov: Novgorod-Seversky 33.26 51.99/Putivl 33.87 51.34/Bryansk 34.36 53.25/Tula 37.62 54.20
pereyaslavl: Yaroslavl 39.87 57.63/Uglich 38.33 57.52/Vladimir 40.41 56.13
polotsk: Orsha 30.42 54.51/Drutsk 29.77 54.35/Pinsk 26.10 52.11
toledo: Madrid -3.70 40.42/Alcalá de Henares -3.36 40.48/Medinaceli -2.43 41.17/Calatrava -3.83 39.07
seville: Écija -5.08 37.54/Jerez de la Frontera -6.14 36.68/Niebla -6.68 37.36/Beja -7.86 38.02/Faro -7.93 37.02/Carmona -5.64 37.47/Ronda -5.16 36.74
badajoz: Mérida -6.34 38.92/Santarém -8.69 39.24/Alcántara -6.88 39.72/Trujillo -5.88 39.46
zaragoza: Huesca -.41 42.14/Tudela -1.61 42.06/Fraga .35 41.52
valencia: Alicante -.48 38.35/Xàtiva -.52 38.99/Teruel -1.11 40.34/Lorca -1.70 37.67/Menorca 4.11 39.89/Ibiza 1.43 38.91
granada: Guadix -3.14 37.30/Baza -2.77 37.49
almoravids: Sala -6.82 34.04/Meknes -5.55 33.89/Safi -9.24 32.30/Taza -4.01 34.22/Ceuta -5.32 35.89/Taroudant -8.88 30.47/Tinmel -8.23 30.99
hammadids: Annaba 7.76 36.90/Biskra 5.73 34.85/Médéa 2.75 36.27/Oran -.64 35.70/Msila 4.54 35.71
zirids: Sousse 10.64 35.83/Sfax 10.76 34.74/Tozeur 8.13 33.92/Béja 9.18 36.73/Ghadames 9.50 30.13
fatimids: Fustat 31.23 30.01/Bilbeis 31.56 30.42/Qus 32.76 25.92/Akhmim 31.75 26.56/Minya 30.76 28.10/Faiyum 30.84 29.31/Tinnis 32.23 31.20/Ascalon 34.55 31.66/Ramla 34.87 31.93/Tyre 35.20 33.27/Sidon 35.37 33.56/Tripoli 35.85 34.44/Tiberias 35.53 32.79/Kerak 35.70 31.18/Jeddah 39.19 21.49/Yanbu 38.06 24.09/Qulzum 32.55 29.97
yemen: Saada 43.76 16.94/Taiz 44.02 13.58/Dhamar 44.40 14.54/Najran 44.13 17.49/Zafar 54.09 17.02/Muscat 58.41 23.59/Nizwa 57.53 22.93/Hofuf 49.59 25.38/Qatif 50.01 26.56/Taif 40.42 21.27
abbasids: Samarra 43.87 34.20/Hillah 44.42 32.48/Anbar 43.70 33.37/Tikrit 43.69 34.60/Kirkuk 44.39 35.47/Erbil 44.01 36.19
marwanids: Mardin 40.74 37.31/Sinjar 41.86 36.32/Raqqa 39.01 35.95/Homs 36.72 34.73/Hama 36.75 35.13/Manbij 37.95 36.53/Harran 39.03 36.86/Khoy 44.95 38.55/Maragha 46.24 37.39
seljuk: Kashan 51.45 33.98/Qom 50.88 34.64/Kermanshah 47.07 34.31/Zanjan 48.49 36.67/Semnan 53.39 35.58/Amol 52.35 36.47/Damghan 54.34 36.17/Sabzevar 57.68 36.21/Qaen 59.18 33.73/Tabas 56.92 33.60/Bam 58.35 29.10/Siraf 52.34 27.67/Shushtar 48.86 32.05/Istakhr 52.91 29.98/Darabgerd 54.54 28.75/Sirjan 55.68 29.45/Bost 64.36 31.50/Farah 62.12 32.37/Termez 67.28 37.22/Amul 63.58 39.07/Nisa 58.21 37.95/Abiward 59.50 37.36
karakhanids: Khujand 69.62 40.28/Akhsikath 71.40 40.90/Osh 72.80 40.51/Taraz 71.37 42.90/Sayram 69.77 42.30/Nakhshab 65.79 38.86/Kesh 66.83 39.05/Yarkand 77.26 38.42/Aksu 80.26 41.17
ghaznavids: Bamyan 67.83 34.82/Gardez 69.23 33.60/Balkh 66.90 36.76/Sialkot 74.53 32.49/Uch 71.06 29.23/Mansura 68.77 25.88/Debal 67.52 24.75/Jalalabad 70.45 34.43
paramara: Mandu 75.40 22.34/Chittor 74.62 24.88/Bhilsa 77.81 23.53
chaulukya: Khambhat 72.62 22.31/Bharuch 72.98 21.71/Junagadh 70.46 21.52/Dwarka 68.97 22.24/Nagaur 73.73 27.20/Ranthambore 76.46 26.02/Mathura 77.68 27.49/Thanesar 76.83 29.97/Jalore 72.62 25.35/Mandore 73.04 26.35
chandela: Mahoba 79.87 25.29/Ajaigarh 80.27 24.90/Orchha 78.64 25.35
kalachuri: Ayodhya 82.20 26.80/Gorakhpur 83.37 26.76/Rohtas 83.92 24.62
pala: Munger 86.47 25.37/Nalanda 85.44 25.14/Tamralipta 87.92 22.29/Sylhet 91.87 24.89/Kotivarsha 88.57 25.40
chalukya: Badami 75.68 15.92/Pattadakal 75.82 15.95/Manyakheta 77.16 17.20/Paithan 75.39 19.48/Nasik 73.79 20.00/Kolhapur 74.23 16.70/Hampi 76.46 15.34/Kurnool 78.04 15.83/Mangalore 74.86 12.91
ganga: Puri 85.83 19.81/Rajahmundry 81.78 17.00/Sambalpur 83.97 21.47
chola: Gangaikonda Cholapuram 79.45 11.21/Kumbakonam 79.38 10.96/Tirunelveli 77.70 8.73/Coimbatore 76.96 11.02/Kaveripattinam 79.85 11.14/Mylapore 80.27 13.03/Tirupati 79.42 13.63
lanka: Anuradhapura 80.39 8.31/Polonnaruwa 81.00 7.94/Galle 80.22 6.05
song: Zhengzhou 113.65 34.75/Luzhou 113.11 36.19/Xingzhou 114.50 37.07/Zhending 114.57 38.15/Hejian 116.10 38.45/Yingtian 115.65 34.41/Xiangzhou 114.35 36.10/Xuchang 113.83 34.02/Nanyang 112.53 33.00/Jiangling 112.19 30.35/Yueyang 113.09 29.37/Changde 111.69 29.04/Shaoyang 111.47 27.24/Chenzhou 113.01 25.79/Shaozhou 113.60 24.81/Chaozhou 116.63 23.67/Wuzhou 111.28 23.48/Yongzhou Nanning 108.37 22.82/Lianzhou 109.20 21.67/Jianzhou 118.32 27.04/Wenzhou 120.70 28.00/Taizhou 121.12 28.84/Suzhou 120.62 31.31/Huzhou 120.09 30.89/Shezhou 118.43 29.86/Xuanzhou 118.76 30.94/Luzhou Hefei 117.28 31.86/Shouzhou 116.79 32.58/Chuzhou 119.02 33.50/Shouchun 116.79 32.58/Mianzhou 104.73 31.47/Langzhou 106.01 31.56/Kuizhou 109.54 31.04/Yazhou 103.00 29.98/Rongzhou 104.62 28.77/Fengxiang 107.40 34.52/Tongzhou 109.93 34.80/Yanzhou 109.49 36.59/Fenzhou 111.75 37.27/Daizhou 112.95 39.07
liao: Youzhou 116.39 39.90/Datong 113.30 40.08/Shenyang 123.43 41.80/Jinzhou 121.13 41.10/Yingzhou 112.73 39.55/Chaoyang 120.45 41.58/Ningjiang 124.82 45.18
xia: Lingzhou 106.34 38.10/Suzhou Jiuquan 98.51 39.74/Guazhou 95.78 40.52
goryeo: Chungju 127.93 36.99/Sangju 128.16 36.41/Naju 126.71 35.03/Gangneung 128.88 37.75/Hamju 127.54 39.92
japan: Otsu 135.86 35.00/Osaka 135.50 34.69/Himeji 134.69 34.84/Okayama 133.93 34.66/Hiroshima 132.46 34.40/Yamaguchi 131.47 34.18/Sakaide 133.85 34.31/Tosa 133.53 33.56/Kumamoto 130.71 32.80/Miyazaki 131.42 31.91/Fukui 136.22 36.06/Kanazawa 136.66 36.56/Nagano 138.19 36.65/Shizuoka 138.38 34.98/Kofu 138.57 35.66/Maebashi 139.06 36.39/Mito 140.47 36.37/Sendai 140.87 38.27/Akita 140.10 39.72
daiviet: Hoa Lu 105.91 20.29/Lang Son 106.76 21.85
pagan: Pegu 96.48 17.34/Toungoo 96.43 18.94/Martaban 97.60 16.53/Tagaung 96.02 23.50/Lamphun 99.01 18.58/Chiang Saen 100.09 20.27
khmer: Lopburi 100.62 14.80/Sukhothai 99.70 17.02/Ubon Ratchathani 104.85 15.23/Champasak 105.87 14.89
srivijaya: Malacca 102.25 2.20/Kota Bharu 102.24 6.12/Padang 100.36 -.95/Medan 98.68 3.59
kediri: Surabaya 112.75 -7.26/Tuban 112.05 -6.90/Semarang 110.42 -6.99/Malang 112.63 -7.98
toltec: Tulancingo 98.37 20.08/Toluca -99.66 19.29/Xochicalco -99.30 18.80/Cempoala -96.41 19.45/Mitla -96.36 16.93/Tututepec -97.60 16.13/Zacatecas -102.57 22.77
maya: Mayapan -89.46 20.63/Tulum -87.43 20.21/Coba -87.73 20.49/Champoton -90.72 19.35
chimu: Tumbes -80.45 -3.57/Piura -80.63 -5.19/Huaraz -77.53 -9.53/Cuenca -79.00 -2.90
tiwanaku: Puno -70.02 -15.84/Cochabamba -66.16 -17.39/Arequipa -71.54 -16.41/Nazca -74.94 -14.83
"""
