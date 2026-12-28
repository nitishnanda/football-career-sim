"""The clubs scripts/build_euro.py adds: the source's name -> the name in the game and the API-Football badge id (0: no badge, so its initials)."""
_T = '''FC Shakhtar Donetsk|Shakhtar Donetsk|550
Dynamo Kyiv|Dynamo Kyiv|572
Trabzonspor|Trabzonspor|998
Galatasaray|Galatasaray|645
Fenerbahce|Fenerbahçe|611
Beşiktaş Jimnastik Kulübü|Beşiktaş|549
Celtic FC|Celtic|247
Sporting CP|Sporting CP|228
SL Benfica|Benfica|211
SC Braga|Braga|217
PSV Eindhoven|PSV Eindhoven|197
Feyenoord Rotterdam|Feyenoord|209
Ajax Amsterdam|Ajax|194
AZ Alkmaar|AZ Alkmaar|201
Panthessalonikios Athlitikos Omilos Konstantinoupoliton|PAOK|619
Olympiakos Syndesmos Filathlon Peiraios|Olympiacos|553
Standard Liège|Standard Liège|733
RSC Anderlecht|Anderlecht|554
KRC Genk|Genk|742
KAA Gent|Gent|631
Club Brugge KV|Club Brugge|569
Basaksehir FK|Başakşehir|564
Vitória Guimarães SC|Vitória Guimarães|224
FC Porto|Porto|212
Panathinaikos Athlitikos Omilos|Panathinaikos|617
FC Copenhagen|Copenhagen|400
Konyaspor|Konyaspor|607
Kasimpasa|Kasımpaşa|1004
Athlitiki Enosi Konstantinoupoleos|AEK Athens|575
Bröndby IF|Brøndby|407
Sivasspor|Sivasspor|1002
Kayserispor|Kayserispor|1001
Vitesse Arnhem|Vitesse|200
Caykur Rizespor|Rizespor|1007
Antalyaspor|Antalyaspor|1005
Rangers FC|Rangers|257
Футбольный клуб "Локомотив" Москва|Lokomotiv Moscow|597
PFK CSKA Moskva|CSKA Moscow|555
FK Spartak Moskva|Spartak Moscow|558
FK Krasnodar|Krasnodar|621
FC Rubin Kazan|Rubin Kazan|1083
AO FK Zenit Sankt-Peterburg|Zenit|596
FC Utrecht|Utrecht|207
Alanyaspor|Alanyaspor|996
RFK Akhmat Grozny|Akhmat Grozny|1085
FC Midtjylland|Midtjylland|397
Hibernian FC|Hibernian|249
FK Rostov|Rostov|779
FK Dinamo Moskva|Dynamo Moscow|1088
Royal Charleroi Sporting Club|Charleroi|736
Royal Antwerp FC|Antwerp|740
Zorya Lugansk|Zorya Luhansk|599
Vorskla Poltava|Vorskla Poltava|1121
Gençlerbirliği Spor Kulübü|Gençlerbirliği|997
Bursaspor|Bursaspor|1003
GD Estoril Praia|Estoril|230
FC Famalicão|Famalicão|242
SC Heerenveen|Heerenveen|210
FC Twente Enschede|Twente|415
Göztepe|Göztepe|994
Gaziantep FK|Gaziantep|3573
Fatih Karagümrük|Karagümrük|3589
PFK Krylya Sovetov Samara|Krylia Sovetov|1079
Oud-Heverlee Leuven|OH Leuven|260
KV Oostende|Oostende|624
KV Mechelen|Mechelen|266
Cercle Brugge|Cercle Brugge|741
Heart of Midlothian FC|Hearts|254
Aberdeen FC|Aberdeen|252
Arsenal Tula|Arsenal Tula|1077
Rio Ave FC|Rio Ave|226
Gil Vicente FC|Gil Vicente|762
Fortuna Sittardia Combinatie|Fortuna Sittard|205
Aris Thessalonikis|Aris|1123
Union Saint-Gilloise|Union Saint-Gilloise|1393
KVC Westerlo|Westerlo|261
SC Dnipro-1|Dnipro-1|3623
Dnipro Dnipropetrovsk (-2020)|Dnipro|9151
Samsunspor|Samsunspor|3603
MKE Ankaragücü|Ankaragücü|1010
Kardemir Karabükspor|Karabükspor|1000
Hatayspor|Hatayspor|3575
Gaziantepspor (- 2020)|Gaziantepspor|1008
Eskisehirspor|Eskişehirspor|3572
Ankaraspor|Ankaraspor|780
Akhisarspor|Akhisarspor|995
Adana Demirspor|Adana Demirspor|3563
Ural Yekaterinburg|Ural|1084
Kuban Krasnodar (-2018)|Kuban Krasnodar|1996
FK Sochi|Sochi|2012
FC Arouca|Arouca|240
Sparta Rotterdam|Sparta Rotterdam|426
NEC Nijmegen|NEC Nijmegen|413
FC Nordsjaelland|Nordsjælland|398
Zulte Waregem|Zulte Waregem|600
KV Kortrijk|Kortrijk|734
Metalist Kharkiv (- 2016)|Metalist Kharkiv|10697
FK Polissya Zhytomyr|Polissya Zhytomyr|0
FC Oleksandriya|Oleksandriya|613
Yeni Malatyaspor|Yeni Malatyaspor|999
Kayseri Erciyesspor|Kayseri Erciyesspor|11099
Eyüpspor|Eyüpspor|3588
Anzhi Makhachkala ( -2022)|Anzhi Makhachkala|1082
Moreirense FC|Moreirense|215
Casa Pia AC|Casa Pia|4716
CF Os Belenenses|Belenenses|221
CD Santa Clara|Santa Clara|227
Avs Futebol|AVS|21595
PEC Zwolle|PEC Zwolle|193
Go Ahead Eagles|Go Ahead Eagles|410
Aarhus GF|AGF Aarhus|406
Sint-Truidense VV|Sint-Truiden|735
Chornomorets Odesa|Chornomorets Odesa|3615
Pendikspor|Pendikspor|3601
Kocaelispor|Kocaelispor|7411
Bodrum FK|Bodrum|3583
Balikesirspor|Balıkesirspor|3568
St. Johnstone FC|St Johnstone|258
FK Ufa|Ufa|1078
Vitória Setúbal FC|Vitória Setúbal|219
SC Farense|Farense|231
Portimonense SC|Portimonense|216
FC Paços de Ferreira|Paços de Ferreira|234
CD Nacional|Nacional|225
Boavista FC|Boavista|222
NAC Breda|NAC Breda|203
FC Groningen|Groningen|202
APS Atromitos Athinon|Atromitos|12260
A.G.S Asteras Tripolis|Asteras Tripolis|955
Viborg FF|Viborg|2070
Silkeborg IF|Silkeborg|2073
Randers FC|Randers|401
Esbjerg fB|Esbjerg|403
Aalborg BK|Aalborg|402
KSC Lokeren (- 2020)|Lokeren|737
KAS Eupen|Eupen|739
FCV Dender EH|Dender|6215
Beerschot VA|Beerschot|263'''.split('\n')
NAMES, BADGES = {}, {}
for _l in _T:
    _s, _n, _b = _l.split('|')
    NAMES[_s] = _n
    if _b != '0': BADGES[_n] = int(_b)
