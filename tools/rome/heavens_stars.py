#!/usr/bin/env python3
"""Writes the stars and constellation figures of the star machine on level 34.

  tools/rome/heavens_stars.py

The table was typed in by hand from the well-known places of the bright stars (J2000):
name, right ascension in hours and minutes, declination in degrees and minutes, brightness
in magnitudes, and color as B-V. The figures join them by name. The output is
data/julius_caesar/heavens_stars.json, in degrees.
"""
import json
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / "data" / "julius_caesar" / "heavens_stars.json"

# Each figure: its name, its stars, and the lines between them, by the short names in front.
FIGURES = {
"Ursa Minor": ("""
a Polaris|2 31.8|89 16|1.98|.6
b Kochab|14 50.7|74 9|2.08|1.47
g Pherkad|15 20.7|71 50|3.0|.05
d Yildun|17 32.2|86 35|4.36|.02
e Epsilon Ursae Minoris|16 46.0|82 2|4.21|.9
z Zeta Ursae Minoris|15 44.1|77 48|4.3|.04
h Eta Ursae Minoris|16 17.5|75 45|4.95|.37""", "a-d-e-z-b-g-h-z"),
"Ursa Major": ("""
a Dubhe|11 3.7|61 45|1.79|1.07
b Merak|11 1.8|56 23|2.37|-.02
g Phecda|11 53.8|53 42|2.44|0
d Megrez|12 15.4|57 2|3.31|.08
e Alioth|12 54.0|55 58|1.77|-.02
z Mizar|13 23.9|54 56|2.27|.02
h Alkaid|13 47.5|49 19|1.86|-.19
o Muscida|8 30.3|60 43|3.36|.84
u Upsilon Ursae Majoris|9 51.0|59 2|3.8|.29
23 23 Ursae Majoris|9 31.5|63 4|3.67|.33
t Theta Ursae Majoris|9 32.9|51 41|3.17|.46
i Talitha|8 59.2|48 2|3.14|.19
k Kappa Ursae Majoris|9 3.6|47 9|3.6|0
l Tania Borealis|10 17.1|42 55|3.45|.03
m Tania Australis|10 22.3|41 30|3.05|1.59
p Psi Ursae Majoris|11 9.7|44 30|3.01|1.14
n Alula Borealis|11 18.5|33 6|3.48|1.4
x Alula Australis|11 18.2|31 32|3.78|.59
c Chi Ursae Majoris|11 46.1|47 47|3.71|1.18""", "h-z-e-d-a-b-g-d a-23-o-u-b u-t-i t-k g-c-p-l p-m c-n-x"),
"Cassiopeia": ("""
b Caph|0 9.2|59 9|2.27|.34
a Schedar|0 40.5|56 32|2.23|1.17
g Gamma Cassiopeiae|0 56.7|60 43|2.47|-.15
d Ruchbah|1 25.8|60 14|2.68|.13
e Segin|1 54.4|63 40|3.38|-.15
h Achird|0 49.1|57 49|3.44|.57""", "b-a-g-d-e"),
"Cepheus": ("""
a Alderamin|21 18.6|62 35|2.51|.22
b Alfirk|21 28.7|70 34|3.23|-.22
g Errai|23 39.3|77 38|3.21|1.03
d Delta Cephei|22 29.2|58 25|3.95|.6
z Zeta Cephei|22 10.9|58 12|3.35|1.57
i Iota Cephei|22 49.7|66 12|3.52|1.05
h Eta Cephei|20 45.3|61 50|3.43|.92""", "a-b-g-i-z-a b-i z-d"),
"Draco": ("""
a Thuban|14 4.4|64 23|3.65|-.05
b Rastaban|17 30.4|52 18|2.79|.98
g Eltanin|17 56.6|51 29|2.23|1.52
x Grumium|17 53.5|56 52|3.75|1.18
n Kuma|17 32.2|55 11|4.1|.26
d Altais|19 12.6|67 40|3.07|1
e Epsilon Draconis|19 48.2|70 16|3.83|.89
c Chi Draconis|18 21.1|72 44|3.57|.49
z Aldhibah|17 8.8|65 43|3.17|-.12
h Athebyne|16 24.0|61 31|2.74|.91
t Theta Draconis|16 1.9|58 34|4.01|.53
i Edasich|15 24.9|58 58|3.29|1.17
k Kappa Draconis|12 33.5|69 47|3.87|-.13
l Giausar|11 31.4|69 20|3.84|1.62""", "l-k-a-i-t-h-z-c-e-d-x-n-b-g-x"),
"Perseus": ("""
a Mirfak|3 24.3|49 52|1.79|.48
b Algol|3 8.2|40 57|2.12|-.05
g Gamma Persei|3 4.8|53 30|2.93|.7
d Delta Persei|3 42.9|47 47|3.01|-.13
e Epsilon Persei|3 57.9|40 1|2.89|-.18
z Zeta Persei|3 54.1|31 53|2.85|.12
x Menkib|3 59.0|35 47|4.04|.01
h Miram|2 50.7|55 54|3.76|1.68
r Rho Persei|3 5.2|38 50|3.39|1.65""", "h-g-a-d-e-x-z a-b-r b-e"),
"Andromeda": ("""
a Alpheratz|0 8.4|29 5|2.06|-.11
b Mirach|1 9.7|35 37|2.06|1.58
g Almach|2 3.9|42 20|2.1|1.37
d Delta Andromedae|0 39.3|30 52|3.27|1.28
m Mu Andromedae|0 56.8|38 30|3.87|.13
n Nu Andromedae|0 49.8|41 5|4.53|-.15""", "a-d-b-g b-m-n"),
"Pegasus": ("""
a Markab|23 4.8|15 12|2.49|-.04
b Scheat|23 3.8|28 5|2.42|1.67
g Algenib|0 13.2|15 11|2.83|-.23
e Enif|21 44.2|9 53|2.39|1.53
z Homam|22 41.5|10 50|3.4|-.09
t Biham|22 10.2|6 12|3.53|.08
h Matar|22 43.0|30 13|2.94|.86
A Alpheratz|0 8.4|29 5|9|-.11""", "a-b-A-g-a-z-t-e b-h"),
"Auriga": ("""
a Capella|5 16.7|46 0|.08|.8
b Menkalinan|5 59.5|44 57|1.9|.03
t Mahasim|5 59.7|37 13|2.62|-.08
i Hassaleh|4 57.0|33 10|2.69|1.53
e Almaaz|5 2.0|43 49|3.0|.54
h Haedus|5 6.5|41 14|3.17|-.18
B Elnath|5 26.3|28 36|9|-.13""", "a-b-t-B-i-h-e-a"),
"Taurus": ("""
a Aldebaran|4 35.9|16 31|.85|1.54
b Elnath|5 26.3|28 36|1.65|-.13
z Tianguan|5 37.6|21 9|3.0|-.19
g Prima Hyadum|4 19.8|15 38|3.65|.99
d Delta Tauri|4 22.9|17 33|3.76|.98
e Ain|4 28.6|19 11|3.53|1.01
t Theta Tauri|4 28.7|15 52|3.4|.18
l Lambda Tauri|4 0.7|12 29|3.47|-.12
o Omicron Tauri|3 24.8|9 2|3.6|.89
1 Alcyone|3 47.5|24 6|2.87|-.09
2 Atlas|3 49.2|24 3|3.63|-.09
3 Electra|3 44.9|24 7|3.7|-.11
4 Maia|3 45.8|24 22|3.87|-.07
5 Merope|3 46.3|23 57|4.18|-.06
6 Taygeta|3 45.2|24 28|4.3|-.11
7 Pleione|3 49.2|24 8|5.05|-.08""", "z-a-t-g-d-e-b g-l-o 3-5-1-2 1-4-3"),
"Orion": ("""
a Betelgeuse|5 55.2|7 24|.5|1.85
b Rigel|5 14.5|-8 12|.12|-.03
g Bellatrix|5 25.1|6 21|1.64|-.22
d Mintaka|5 32.0|-0 18|2.23|-.22
e Alnilam|5 36.2|-1 12|1.7|-.18
z Alnitak|5 40.8|-1 57|1.77|-.21
k Saiph|5 47.8|-9 40|2.06|-.17
l Meissa|5 35.1|9 56|3.33|-.18
i Hatysa|5 35.4|-5 55|2.77|-.24
t The Orion Nebula|5 35.3|-5 23|4.0|.02
p Tabit|4 49.8|6 58|3.19|.45
q Pi-4 Orionis|4 51.2|5 36|3.69|-.17
r Pi-5 Orionis|4 54.3|2 26|3.72|-.18
o Pi-2 Orionis|4 50.6|8 54|4.36|.01""", "a-l-g-d-e-z-a z-k-b-d g-p o-p-q-r"),
"Canis Major": ("""
a Sirius|6 45.1|-16 43|-1.46|0
b Mirzam|6 22.7|-17 57|1.98|-.23
d Wezen|7 8.4|-26 24|1.84|.68
e Adhara|6 58.6|-28 58|1.5|-.21
h Aludra|7 24.1|-29 18|2.45|-.08
z Furud|6 20.3|-30 4|3.02|-.19
o Omicron Canis Majoris|7 3.0|-23 50|3.02|-.08""", "b-a-o-d-e d-h e-z"),
"Canis Minor": ("""
a Procyon|7 39.3|5 14|.34|.42
b Gomeisa|7 27.2|8 17|2.9|-.09""", "a-b"),
"Gemini": ("""
a Castor|7 34.6|31 53|1.58|.03
b Pollux|7 45.3|28 2|1.14|1
g Alhena|6 37.7|16 24|1.93|0
d Wasat|7 20.1|21 59|3.53|.34
e Mebsuta|6 43.9|25 8|2.98|1.4
m Tejat|6 23.0|22 31|2.88|1.64
h Propus|6 14.9|22 30|3.28|1.6
z Mekbuda|7 4.1|20 34|3.79|.79
x Alzirr|6 45.3|12 54|3.36|.43
k Kappa Geminorum|7 44.4|24 24|3.57|.93
l Lambda Geminorum|7 18.1|16 32|3.58|.11
t Tau Geminorum|7 11.1|30 15|4.41|1.26""", "a-t-e-m-h b-d-z-g d-l-x a-b-k"),
"Cancer": ("""
b Tarf|8 16.5|9 11|3.52|1.48
d Asellus Australis|8 44.7|18 9|3.94|1.08
g Asellus Borealis|8 43.3|21 28|4.66|.02
a Acubens|8 58.5|11 51|4.25|.14
i Iota Cancri|8 46.7|28 46|4.02|1.01""", "i-g-d-a d-b"),
"Leo": ("""
a Regulus|10 8.4|11 58|1.35|-.11
b Denebola|11 49.1|14 34|2.14|.09
g Algieba|10 20.0|19 50|2.0|1.15
d Zosma|11 14.1|20 31|2.56|.12
t Chertan|11 14.2|15 26|3.34|0
e Epsilon Leonis|9 45.9|23 46|2.98|.8
m Rasalas|9 52.8|26 0|3.88|1.22
z Adhafera|10 16.7|23 25|3.44|.31
h Eta Leonis|10 7.3|16 46|3.52|-.03
r Rho Leonis|10 32.8|9 18|3.85|-.14""", "a-h-g-z-m-e g-d-b-t-a d-t"),
"Virgo": ("""
a Spica|13 25.2|-11 10|.97|-.23
b Zavijava|11 50.7|1 46|3.61|.55
g Porrima|12 41.7|-1 27|2.74|.36
d Minelauva|12 55.6|3 24|3.38|1.58
e Vindemiatrix|13 2.2|10 58|2.83|.94
h Zaniah|12 19.9|-0 40|3.89|.02
z Heze|13 34.7|-0 36|3.37|.11
t Theta Virginis|13 10.0|-5 32|4.38|-.01
m Mu Virginis|14 43.1|-5 39|3.88|.38
i Syrma|14 16.0|-6 0|4.08|.52""", "b-h-g-d-e g-t-a d-z-i-m"),
"Bootes": ("""
a Arcturus|14 15.7|19 11|-.04|1.23
b Nekkar|15 1.9|40 23|3.5|.97
g Seginus|14 32.1|38 18|3.03|.19
d Delta Bootis|15 15.5|33 19|3.47|.95
e Izar|14 45.0|27 4|2.37|.97
h Muphrid|13 54.7|18 24|2.68|.58
r Rho Bootis|14 31.8|30 22|3.58|1.3
z Zeta Bootis|14 41.1|13 44|3.78|.05""", "h-a-e-d-b-g-r-a-z"),
"Corona Borealis": ("""
a Alphecca|15 34.7|26 43|2.23|-.02
b Nusakan|15 27.8|29 6|3.68|.28
g Gamma Coronae|15 42.7|26 18|3.84|0
t Theta Coronae|15 32.9|31 22|4.14|-.13
d Delta Coronae|15 49.6|26 4|4.63|.8
e Epsilon Coronae|15 57.6|26 53|4.15|1.23""", "t-b-a-g-d-e"),
"Hercules": ("""
a Rasalgethi|17 14.6|14 23|3.0|1.44
b Kornephoros|16 30.2|21 29|2.77|.94
d Sarin|17 15.0|24 50|3.14|.08
z Zeta Herculis|16 41.3|31 36|2.81|.65
h Eta Herculis|16 42.9|38 55|3.53|.92
p Pi Herculis|17 15.0|36 49|3.16|1.44
e Epsilon Herculis|17 0.3|30 56|3.92|-.01
g Gamma Herculis|16 21.9|19 9|3.75|.27
m Mu Herculis|17 46.5|27 43|3.42|.75
x Xi Herculis|17 57.8|29 15|3.7|.94
t Theta Herculis|17 56.3|37 15|3.86|1.35
i Iota Herculis|17 39.5|46 0|3.8|-.18
s Sigma Herculis|16 34.1|42 26|4.2|-.01""", "g-b-z-h-p-e-z e-d-a-b p-t-i h-s d-m-x"),
"Lyra": ("""
a Vega|18 36.9|38 47|.03|0
b Sheliak|18 50.1|33 22|3.45|0
g Sulafat|18 58.9|32 41|3.24|-.05
d Delta Lyrae|18 54.5|36 54|4.3|1.68
z Zeta Lyrae|18 44.8|37 36|4.36|.19""", "a-z-d-g-b-z"),
"Cygnus": ("""
a Deneb|20 41.4|45 17|1.25|.09
b Albireo|19 30.7|27 58|3.08|1.13
g Sadr|20 22.2|40 15|2.2|.68
d Fawaris|19 45.0|45 8|2.87|-.03
e Aljanah|20 46.2|33 58|2.46|1.03
z Zeta Cygni|21 12.9|30 14|3.2|.99
c Eta Cygni|19 56.3|35 5|3.89|1.02
i Iota Cygni|19 29.7|51 44|3.79|.14""", "a-g-c-b i-d-g-e-z"),
"Aquila": ("""
a Altair|19 50.8|8 52|.77|.22
b Alshain|19 55.3|6 24|3.71|.86
g Tarazed|19 46.3|10 37|2.72|1.52
z Zeta Aquilae|19 5.4|13 52|2.99|.01
d Delta Aquilae|19 25.5|3 7|3.36|.32
l Lambda Aquilae|19 6.2|-4 53|3.44|-.09
t Theta Aquilae|20 11.3|-0 49|3.23|-.07
h Eta Aquilae|19 52.5|1 0|3.9|.89""", "g-a-b-h-t g-z-d-l a-d-h"),
"Delphinus": ("""
a Sualocin|20 39.6|15 55|3.77|-.06
b Rotanev|20 37.5|14 36|3.63|.44
g Gamma Delphini|20 46.7|16 7|3.9|1.04
d Delta Delphini|20 43.5|15 4|4.43|.32
e Aldulfin|20 33.2|11 18|4.03|-.13""", "e-b-a-g-d-b"),
"Aries": ("""
a Hamal|2 7.2|23 28|2.0|1.15
b Sheratan|1 54.6|20 48|2.64|.13
g Mesarthim|1 53.5|19 18|3.88|-.04
c 41 Arietis|2 50.0|27 16|3.63|-.1""", "g-b-a-c"),
"Cetus": ("""
a Menkar|3 2.3|4 5|2.53|1.64
b Diphda|0 43.6|-17 59|2.02|1.02
g Gamma Ceti|2 43.3|3 14|3.47|.09
h Eta Ceti|1 8.6|-10 11|3.45|1.16
t Theta Ceti|1 24.0|-8 11|3.6|1.06
z Baten Kaitos|1 51.5|-10 20|3.74|1.14
u Tau Ceti|1 44.1|-15 56|3.5|.72
i Iota Ceti|0 19.4|-8 49|3.56|1.22
o Mira|2 19.3|-2 59|3.5|1.4""", "a-g-o-z-t-h-b-u-z h-i"),
"Eridanus": ("""
b Cursa|5 7.8|-5 5|2.79|.13
g Zaurak|3 58.0|-13 31|2.95|1.59
d Rana|3 43.2|-9 46|3.54|.92
e Epsilon Eridani|3 32.9|-9 27|3.73|.88
n Nu Eridani|4 36.3|-3 21|3.93|-.21
o Omicron Eridani|4 11.9|-6 50|4.04|.33
h Azha|2 56.4|-8 54|3.89|1.11""", "b-n-o-g-d-e-h"),
"Lepus": ("""
a Arneb|5 32.7|-17 49|2.58|.21
b Nihal|5 28.2|-20 46|2.84|.82
g Gamma Leporis|5 44.5|-22 27|3.6|.47
e Epsilon Leporis|5 5.5|-22 22|3.19|1.46
m Mu Leporis|5 12.9|-16 12|3.31|-.11
z Zeta Leporis|5 47.0|-14 49|3.55|.1""", "m-a-b-e-m a-z b-g"),
"Hydra": ("""
a Alphard|9 27.6|-8 40|1.98|1.44
z Zeta Hydrae|8 55.4|5 57|3.11|1
e Epsilon Hydrae|8 46.8|6 25|3.38|.68
d Delta Hydrae|8 37.7|5 42|4.16|0
s Sigma Hydrae|8 38.8|3 20|4.44|1.21
t Theta Hydrae|9 14.4|2 19|3.88|-.06
l Lambda Hydrae|10 10.6|-12 21|3.61|1.01
n Nu Hydrae|10 49.6|-16 12|3.11|1.25
g Gamma Hydrae|13 18.9|-23 10|3.0|.92
u Upsilon Hydrae|9 51.5|-14 51|4.12|.92
x Xi Hydrae|11 33.0|-31 51|3.54|.94""", "z-e-d-s-z-t-a-u-l-n-x-g"),
"Corvus": ("""
g Gienah|12 15.8|-17 33|2.59|-.11
d Algorab|12 29.9|-16 31|2.95|-.05
b Kraz|12 34.4|-23 24|2.65|.89
e Minkar|12 10.1|-22 37|3.0|1.33""", "g-d-b-e-g"),
"Libra": ("""
b Zubeneschamali|15 17.0|-9 23|2.61|-.11
a Zubenelgenubi|14 50.9|-16 3|2.75|.15
s Brachium|15 4.1|-25 17|3.29|1.7
g Gamma Librae|15 35.5|-14 47|3.91|1.01""", "s-a-b-g a-g"),
"Scorpius": ("""
a Antares|16 29.4|-26 26|.96|1.83
b Acrab|16 5.4|-19 48|2.62|-.07
d Dschubba|16 0.3|-22 37|2.32|-.12
p Pi Scorpii|15 58.9|-26 7|2.89|-.19
t Tau Scorpii|16 35.9|-28 13|2.82|-.25
e Larawag|16 50.2|-34 18|2.29|1.15
s Sigma Scorpii|16 21.2|-25 36|2.89|.13
l Shaula|17 33.6|-37 6|1.63|-.22
k Kappa Scorpii|17 42.5|-39 2|2.41|-.22
m Mu Scorpii|16 51.9|-38 3|3.0|-.2""", "b-d-p d-s-a-t-e-m-k-l"),
"Sagittarius": ("""
e Kaus Australis|18 24.2|-34 23|1.85|-.03
s Nunki|18 55.3|-26 18|2.02|-.22
d Kaus Media|18 21.0|-29 50|2.7|1.38
l Kaus Borealis|18 28.0|-25 25|2.81|1.04
z Ascella|19 2.6|-29 53|2.6|.08
f Phi Sagittarii|18 45.7|-26 59|3.17|-.11
t Tau Sagittarii|19 6.9|-27 40|3.32|1.19
g Alnasl|18 5.8|-30 25|2.99|1""", "g-d-e-z-t-s-f-z f-d-l-f g-e"),
"Ophiuchus": ("""
a Rasalhague|17 34.9|12 34|2.08|.15
b Cebalrai|17 43.5|4 34|2.77|1.16
h Sabik|17 10.4|-15 43|2.43|.06
z Zeta Ophiuchi|16 37.2|-10 34|2.56|.02
d Yed Prior|16 14.3|-3 42|2.74|1.58
e Yed Posterior|16 18.3|-4 42|3.24|.96
k Kappa Ophiuchi|16 57.7|9 23|3.2|1.15""", "a-b-h-z-e-d-k-a"),
"Serpens": ("""
a Unukalhai|15 44.3|6 26|2.65|1.17
b Beta Serpentis|15 46.2|15 25|3.67|.06
g Gamma Serpentis|15 56.5|15 40|3.85|.48
d Delta Serpentis|15 34.8|10 32|3.8|.26
e Epsilon Serpentis|15 50.8|4 29|3.71|.15
m Mu Serpentis|15 49.6|-3 26|3.53|-.04
k Kappa Serpentis|15 48.7|18 8|4.09|1.62""", "m-e-a-d-b-k-g-b"),
"Capricornus": ("""
d Deneb Algedi|21 47.0|-16 8|2.87|.29
b Dabih|20 21.0|-14 47|3.08|.79
a Algedi|20 18.1|-12 33|3.57|.94
g Nashira|21 40.1|-16 40|3.68|.32
z Zeta Capricorni|21 26.7|-22 25|3.74|1
o Omega Capricorni|20 51.8|-26 55|4.11|1.64""", "a-b-o-z-d-g-b"),
"Aquarius": ("""
b Sadalsuud|21 31.6|-5 34|2.91|.83
a Sadalmelik|22 5.8|-0 19|2.96|.98
d Skat|22 54.6|-15 49|3.27|.05
g Sadachbia|22 21.7|-1 23|3.84|-.05
z Zeta Aquarii|22 28.8|-0 1|3.65|.38
e Albali|20 47.7|-9 30|3.77|0
l Lambda Aquarii|22 52.6|-7 35|3.74|1.64
h Eta Aquarii|22 35.4|-0 7|4.02|-.09""", "e-b-a-g-z-h-l-d"),
"Piscis Austrinus": ("""
a Fomalhaut|22 57.7|-29 37|1.16|.09""", ""),
"Pisces": ("""
h Alpherg|1 31.5|15 21|3.62|.97
g Gamma Piscium|23 17.2|3 17|3.69|.92
a Alrescha|2 2.0|2 46|3.82|.03
w Omega Piscium|23 59.3|6 52|4.01|.42
d Delta Piscium|0 48.7|7 35|4.43|1.5
e Epsilon Piscium|1 2.9|7 53|4.28|.96
i Iota Piscium|23 39.9|5 38|4.13|.51
o Omicron Piscium|1 45.4|9 9|4.26|.96""", "h-o-a-e-d-w-i-g"),
"Triangulum": ("""
b Beta Trianguli|2 9.5|34 59|3.0|.14
a Mothallah|1 53.1|29 35|3.41|.49
g Gamma Trianguli|2 17.3|33 51|4.01|.02""", "a-b-g-a"),
"Canes Venatici": ("""
a Cor Caroli|12 56.0|38 19|2.9|-.12
b Chara|12 33.7|41 21|4.26|.59""", "a-b"),
"Lynx": ("""
a Alpha Lyncis|9 21.1|34 24|3.13|1.55
b 38 Lyncis|9 18.8|36 48|3.82|.06""", "a-b"),
"Puppis": ("""
z Naos|8 3.6|-40 0|2.25|-.27
r Tureis|8 7.5|-24 18|2.81|.43
p Pi Puppis|7 17.1|-37 6|2.7|1.62
x Azmidi|7 49.3|-24 52|3.34|1.24""", "z-p-x-r-z"),
"Vela": ("""
l Suhail|9 8.0|-43 26|2.21|1.66
g Regor|8 9.5|-47 20|1.78|-.22""", "g-l"),
"Columba": ("""
a Phact|5 39.6|-34 4|2.64|-.12
b Wazn|5 51.0|-35 46|3.12|1.16""", "a-b"),
}
# Bright stars that belong to no figure, so that the gaps between have something in them.
OTHERS = """
Alpha Camelopardalis|4 54.1|66 21|4.29|.03
Beta Camelopardalis|5 3.4|60 27|4.03|.92
Zeta Lacertae|22 31.3|50 17|3.77|.01
Alpha Coma Berenices|13 10.0|17 32|4.32|.45
Beta Coma Berenices|13 11.9|27 53|4.26|.57
Gamma Coma Berenices|12 26.9|28 16|4.35|1.13
Praecipua|10 53.3|34 13|3.83|1.04
Alpha Sextantis|10 7.9|-0 22|4.49|-.04
Delta Crateris|11 19.3|-14 47|3.56|1.12
Alkes|10 59.8|-18 18|4.07|1.09
Alpha Monocerotis|7 41.2|-9 33|3.93|1.02
Beta Monocerotis|6 28.8|-7 2|3.92|-.1
Alpha Scuti|18 35.2|-8 15|3.85|1.33
Gamma Sagittae|19 58.8|19 30|3.47|1.57
Kitalpha|21 15.8|5 15|3.92|.53
Alkalurops|15 24.5|37 23|4.31|.31
Alcor|13 25.2|54 59|4.0|.16
"""


def degrees(ra, dec):
    h, m = map(float, ra.split())
    d, minutes = dec.split()
    south = d.startswith("-")
    value = abs(float(d)) + float(minutes) / 60
    return round((h + m / 60) * 15, 3), round(-value if south else value, 3)


def main():
    stars, figures = [], []
    for name, (table, lines) in FIGURES.items():
        index = {}
        for row in table.strip().split("\n"):
            full, ra, dec, mag, color = row.split("|")
            key, full = full.split(" ", 1)
            old = next((i for i, s in enumerate(stars) if s[0] == full), None)
            if old is None:
                stars.append([full, *degrees(ra, dec), float(mag), float(color), len(figures)])
                old = len(stars) - 1
            index[key] = old
            stars[old][3] = min(stars[old][3], float(mag))
        joined = []
        for run in lines.split():
            keys = run.split("-")
            joined += [[index[a], index[c]] for a, c in zip(keys, keys[1:])]
        figures.append({"name": name, "lines": joined})
    for row in OTHERS.strip().split("\n"):
        full, ra, dec, mag, color = row.split("|")
        stars.append([full, *degrees(ra, dec), float(mag), float(color), -1])
    rows = ",\n".join("  " + json.dumps(s) for s in stars)
    lines = ",\n".join("  " + json.dumps(f) for f in figures)
    OUT.write_text('{\n "stars": [\n%s\n ],\n "figures": [\n%s\n ]\n}\n' % (rows, lines))
    print(len(stars), "stars,", len(figures), "figures")


main()
