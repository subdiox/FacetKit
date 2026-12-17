# Paired observations

Each row represents a process for paced runs or a 300-frame trial in the render sweep. See [methods and interpretation](Performance.md).

## accepted-render

```text
Ren.model3.json
Cubism 1281.58/1919.17 3126.75/4665.38 4893.87/6615.62
FacetKit 332.12/958.92 1354.00/1449.54 1943.58/2865.29
FacetKit 272.71/763.67 1352.17/1494.25 1920.88/2366.63
Cubism 775.29/1104.17 1865.50/3225.54 2809.12/4296.42
MAE 0.0001 above8 0.0002%
kei_vowels_pro.model3.json
Cubism 49.29/60.54 67.58/198.62 256.08/403.38
FacetKit 25.00/34.75 39.12/40.00 193.75/247.71
FacetKit 24.83/32.29 39.33/40.12 182.17/216.54
Cubism 52.17/66.71 63.25/96.12 229.21/292.17
MAE 0.0007 above8 0.0001%
Haru.model3.json
Cubism 65.29/83.46 120.50/151.17 323.29/374.58
FacetKit 37.17/42.04 90.12/96.87 266.25/284.54
FacetKit 36.88/39.58 90.21/97.00 265.08/283.25
Cubism 65.33/77.96 120.50/151.00 323.58/367.21
MAE 0.0000 above8 0.0000%
Hiyori.model3.json
Cubism 80.33/127.25 144.75/292.50 351.54/553.96
FacetKit 31.33/37.29 91.42/97.04 243.46/263.46
FacetKit 31.54/42.83 94.96/100.46 249.71/286.54
Cubism 79.00/115.96 145.00/170.75 352.38/424.92
MAE 0.0000 above8 0.0000%
Mao.model3.json
Cubism 135.17/181.54 122.75/173.63 383.50/519.54
FacetKit 57.29/67.50 65.38/88.71 245.04/305.71
FacetKit 56.13/66.92 64.12/68.88 246.00/283.71
Cubism 130.96/157.96 124.00/155.37 377.62/444.17
MAE 0.0006 above8 0.0019%
Mark.model3.json
Cubism 37.04/59.96 70.75/180.29 245.96/384.54
FacetKit 18.50/24.04 43.42/50.54 196.54/219.08
FacetKit 18.25/24.04 44.17/53.83 186.58/232.00
Cubism 34.46/45.79 62.37/97.13 207.50/261.33
MAE 0.0000 above8 0.0001%
Natori.model3.json
Cubism 97.71/119.37 111.08/220.08 347.12/465.17
FacetKit 46.83/53.17 39.37/42.00 226.75/249.04
FacetKit 47.00/53.79 39.25/41.50 226.62/243.96
Cubism 96.37/114.46 110.96/132.13 345.79/378.54
MAE 0.0000 above8 0.0000%
Rice.model3.json
Cubism 88.75/104.25 100.50/229.25 324.71/469.87
FacetKit 42.13/53.17 43.25/48.25 221.46/252.04
FacetKit 42.54/48.83 43.00/46.92 223.58/243.54
Cubism 90.62/112.25 102.38/128.13 334.33/401.92
MAE 0.0002 above8 0.0008%
Wanko.model3.json
Cubism 23.38/29.08 27.38/119.67 190.13/294.29
FacetKit 14.29/19.75 26.58/27.21 134.71/161.33
FacetKit 14.37/17.38 26.88/27.25 145.58/162.50
Cubism 22.75/26.83 27.25/27.58 160.00/176.00
MAE 0.0000 above8 0.0000%
```

## accepted-res

```text
Ren.model3.json
RESOURCE official first_ms=93.45 cpu_pct=32.84 rss_mib=61.75 peak_mib=74.00 fps=119.99 late=9
RESOURCE native first_ms=70.27 cpu_pct=23.02 rss_mib=34.81 peak_mib=46.31 fps=119.95 late=0
RESOURCE native first_ms=72.59 cpu_pct=20.96 rss_mib=34.91 peak_mib=46.36 fps=119.94 late=0
RESOURCE official first_ms=115.37 cpu_pct=33.22 rss_mib=62.06 peak_mib=74.78 fps=119.98 late=3
kei_vowels_pro.model3.json
RESOURCE official first_ms=90.45 cpu_pct=8.20 rss_mib=56.88 peak_mib=71.81 fps=119.94 late=0
RESOURCE native first_ms=67.46 cpu_pct=5.20 rss_mib=32.17 peak_mib=45.20 fps=119.91 late=0
RESOURCE native first_ms=68.82 cpu_pct=4.41 rss_mib=32.31 peak_mib=45.41 fps=119.97 late=0
RESOURCE official first_ms=95.32 cpu_pct=8.35 rss_mib=56.94 peak_mib=71.89 fps=119.92 late=0
Haru.model3.json
RESOURCE official first_ms=105.19 cpu_pct=9.46 rss_mib=73.67 peak_mib=88.42 fps=119.92 late=0
RESOURCE native first_ms=85.64 cpu_pct=6.68 rss_mib=49.17 peak_mib=62.03 fps=119.94 late=0
RESOURCE native first_ms=83.22 cpu_pct=6.65 rss_mib=49.05 peak_mib=61.88 fps=119.99 late=0
RESOURCE official first_ms=110.17 cpu_pct=9.67 rss_mib=73.84 peak_mib=88.69 fps=119.94 late=0
Hiyori.model3.json
RESOURCE official first_ms=105.58 cpu_pct=11.02 rss_mib=74.27 peak_mib=90.11 fps=119.94 late=0
RESOURCE native first_ms=84.87 cpu_pct=6.31 rss_mib=48.97 peak_mib=63.05 fps=119.93 late=0
RESOURCE native first_ms=87.94 cpu_pct=6.01 rss_mib=48.98 peak_mib=63.08 fps=119.92 late=0
RESOURCE official first_ms=111.84 cpu_pct=11.24 rss_mib=74.25 peak_mib=90.09 fps=119.94 late=0
Mao.model3.json
RESOURCE official first_ms=118.54 cpu_pct=17.17 rss_mib=60.09 peak_mib=75.80 fps=119.92 late=0
RESOURCE native first_ms=102.92 cpu_pct=7.77 rss_mib=34.66 peak_mib=48.38 fps=119.93 late=0
RESOURCE native first_ms=95.78 cpu_pct=7.60 rss_mib=34.22 peak_mib=48.05 fps=119.93 late=1
RESOURCE official first_ms=120.70 cpu_pct=15.70 rss_mib=60.11 peak_mib=75.80 fps=119.93 late=0
Mark.model3.json
RESOURCE official first_ms=95.73 cpu_pct=8.50 rss_mib=56.73 peak_mib=70.80 fps=119.93 late=0
RESOURCE native first_ms=67.61 cpu_pct=5.62 rss_mib=31.97 peak_mib=44.62 fps=119.92 late=0
RESOURCE native first_ms=67.04 cpu_pct=5.39 rss_mib=31.94 peak_mib=44.62 fps=119.93 late=0
RESOURCE official first_ms=96.08 cpu_pct=7.33 rss_mib=56.80 peak_mib=70.80 fps=119.93 late=0
Natori.model3.json
RESOURCE official first_ms=100.40 cpu_pct=10.43 rss_mib=58.92 peak_mib=74.50 fps=119.95 late=0
RESOURCE native first_ms=71.86 cpu_pct=5.04 rss_mib=33.64 peak_mib=47.25 fps=119.93 late=0
RESOURCE native first_ms=69.81 cpu_pct=6.01 rss_mib=33.62 peak_mib=47.25 fps=119.93 late=0
RESOURCE official first_ms=92.56 cpu_pct=6.30 rss_mib=58.92 peak_mib=74.61 fps=119.93 late=0
Rice.model3.json
RESOURCE official first_ms=106.48 cpu_pct=12.54 rss_mib=74.80 peak_mib=89.72 fps=119.98 late=0
RESOURCE native first_ms=78.09 cpu_pct=4.07 rss_mib=49.11 peak_mib=62.12 fps=119.94 late=0
RESOURCE native first_ms=82.91 cpu_pct=4.27 rss_mib=49.16 peak_mib=62.09 fps=119.93 late=0
RESOURCE official first_ms=113.55 cpu_pct=5.97 rss_mib=74.62 peak_mib=89.28 fps=119.93 late=0
Wanko.model3.json
RESOURCE official first_ms=85.58 cpu_pct=2.85 rss_mib=44.22 peak_mib=46.73 fps=119.98 late=0
RESOURCE native first_ms=59.76 cpu_pct=2.58 rss_mib=19.70 peak_mib=20.62 fps=119.93 late=0
RESOURCE native first_ms=55.64 cpu_pct=2.73 rss_mib=19.61 peak_mib=20.56 fps=119.94 late=0
RESOURCE official first_ms=86.20 cpu_pct=2.70 rss_mib=44.45 peak_mib=46.88 fps=119.93 late=0
```

## clip-more

```text
Mao.model3.json
RESOURCE official first_ms=118.74 cpu_pct=16.82 rss_mib=60.16 peak_mib=75.86 fps=119.94 late=0
RESOURCE native first_ms=93.78 cpu_pct=7.78 rss_mib=34.28 peak_mib=48.12 fps=119.94 late=0
RESOURCE native first_ms=95.32 cpu_pct=8.81 rss_mib=34.27 peak_mib=48.02 fps=119.94 late=0
RESOURCE official first_ms=124.17 cpu_pct=17.82 rss_mib=60.17 peak_mib=75.83 fps=119.94 late=0
Wanko.model3.json
RESOURCE official first_ms=87.08 cpu_pct=6.91 rss_mib=44.22 peak_mib=46.70 fps=119.93 late=0
RESOURCE native first_ms=58.00 cpu_pct=5.60 rss_mib=19.62 peak_mib=20.53 fps=119.98 late=0
RESOURCE native first_ms=59.76 cpu_pct=4.38 rss_mib=19.73 peak_mib=20.69 fps=119.93 late=0
RESOURCE official first_ms=89.77 cpu_pct=4.79 rss_mib=44.19 peak_mib=46.70 fps=119.95 late=0
```

## Earlier 60 Hz

```text
kei_vowels_pro.model3.json
RESOURCE official first_ms=84.64 cpu_pct=4.42 rss_mib=56.94 peak_mib=72.05 fps=59.96 late=0
RESOURCE native first_ms=71.37 cpu_pct=2.97 rss_mib=32.02 peak_mib=45.28 fps=59.96 late=0
RESOURCE native first_ms=69.92 cpu_pct=3.18 rss_mib=32.06 peak_mib=45.39 fps=59.97 late=0
RESOURCE official first_ms=96.41 cpu_pct=5.22 rss_mib=56.75 peak_mib=71.55 fps=60.00 late=0
Haru.model3.json
RESOURCE official first_ms=104.54 cpu_pct=6.58 rss_mib=73.42 peak_mib=88.31 fps=59.96 late=0
RESOURCE native first_ms=78.79 cpu_pct=2.44 rss_mib=48.52 peak_mib=61.78 fps=59.95 late=0
RESOURCE native first_ms=64.23 cpu_pct=1.22 rss_mib=48.52 peak_mib=61.80 fps=59.96 late=0
RESOURCE official first_ms=92.71 cpu_pct=3.85 rss_mib=73.27 peak_mib=88.34 fps=59.96 late=0
Hiyori.model3.json
RESOURCE official first_ms=109.84 cpu_pct=5.38 rss_mib=74.02 peak_mib=89.72 fps=59.96 late=0
RESOURCE native first_ms=86.74 cpu_pct=3.37 rss_mib=48.86 peak_mib=63.11 fps=60.00 late=0
RESOURCE native first_ms=82.63 cpu_pct=3.94 rss_mib=48.80 peak_mib=63.14 fps=59.96 late=0
RESOURCE official first_ms=111.70 cpu_pct=5.84 rss_mib=74.02 peak_mib=89.84 fps=59.96 late=0
Mao.model3.json
RESOURCE official first_ms=118.44 cpu_pct=9.08 rss_mib=59.83 peak_mib=75.81 fps=59.97 late=0
RESOURCE native first_ms=96.17 cpu_pct=4.81 rss_mib=33.80 peak_mib=48.09 fps=59.96 late=0
RESOURCE native first_ms=95.95 cpu_pct=5.05 rss_mib=33.81 peak_mib=48.14 fps=59.96 late=0
RESOURCE official first_ms=123.34 cpu_pct=6.76 rss_mib=59.75 peak_mib=76.25 fps=59.96 late=0
Mark.model3.json
RESOURCE official first_ms=77.02 cpu_pct=2.94 rss_mib=56.28 peak_mib=70.83 fps=59.99 late=0
RESOURCE native first_ms=60.03 cpu_pct=2.56 rss_mib=31.72 peak_mib=44.72 fps=59.96 late=0
RESOURCE native first_ms=63.82 cpu_pct=2.67 rss_mib=31.67 peak_mib=44.72 fps=59.96 late=0
RESOURCE official first_ms=92.13 cpu_pct=3.98 rss_mib=56.05 peak_mib=70.62 fps=59.99 late=0
Natori.model3.json
RESOURCE official first_ms=101.11 cpu_pct=8.73 rss_mib=58.67 peak_mib=74.52 fps=59.98 late=0
RESOURCE native first_ms=70.51 cpu_pct=3.35 rss_mib=33.31 peak_mib=47.25 fps=59.99 late=0
RESOURCE native first_ms=57.54 cpu_pct=2.84 rss_mib=33.48 peak_mib=47.42 fps=59.99 late=0
RESOURCE official first_ms=103.86 cpu_pct=7.61 rss_mib=58.66 peak_mib=74.44 fps=59.97 late=0
Ren.model3.json
RESOURCE official first_ms=104.54 cpu_pct=22.81 rss_mib=61.31 peak_mib=73.97 fps=59.96 late=0
RESOURCE native first_ms=65.87 cpu_pct=15.07 rss_mib=34.69 peak_mib=46.36 fps=59.98 late=0
RESOURCE native first_ms=73.11 cpu_pct=17.45 rss_mib=34.75 peak_mib=46.33 fps=59.97 late=0
RESOURCE official first_ms=110.60 cpu_pct=26.12 rss_mib=61.41 peak_mib=73.95 fps=59.98 late=0
Rice.model3.json
RESOURCE official first_ms=103.66 cpu_pct=5.12 rss_mib=74.39 peak_mib=89.22 fps=59.96 late=0
RESOURCE native first_ms=65.20 cpu_pct=1.17 rss_mib=49.14 peak_mib=62.28 fps=59.98 late=0
RESOURCE native first_ms=61.59 cpu_pct=1.16 rss_mib=48.94 peak_mib=62.17 fps=59.96 late=0
RESOURCE official first_ms=97.54 cpu_pct=5.31 rss_mib=74.86 peak_mib=89.39 fps=59.96 late=0
Wanko.model3.json
RESOURCE official first_ms=87.57 cpu_pct=2.91 rss_mib=43.94 peak_mib=46.69 fps=59.96 late=0
RESOURCE native first_ms=58.92 cpu_pct=2.12 rss_mib=19.47 peak_mib=20.62 fps=59.96 late=0
RESOURCE native first_ms=61.62 cpu_pct=2.78 rss_mib=19.45 peak_mib=20.69 fps=59.96 late=0
RESOURCE official first_ms=90.19 cpu_pct=3.40 rss_mib=44.05 peak_mib=46.69 fps=59.96 late=0
```

## Earlier 120 Hz

```text
kei_vowels_pro.model3.json
RESOURCE official first_ms=78.32 cpu_pct=7.39 rss_mib=56.78 peak_mib=71.61 fps=119.97 late=0
RESOURCE native first_ms=66.89 cpu_pct=4.46 rss_mib=32.11 peak_mib=45.30 fps=119.93 late=0
RESOURCE native first_ms=67.46 cpu_pct=4.34 rss_mib=32.11 peak_mib=45.27 fps=119.93 late=0
RESOURCE official first_ms=98.69 cpu_pct=8.45 rss_mib=57.05 peak_mib=71.84 fps=119.92 late=0
Haru.model3.json
RESOURCE official first_ms=104.80 cpu_pct=9.20 rss_mib=73.31 peak_mib=88.64 fps=119.93 late=0
RESOURCE native first_ms=79.03 cpu_pct=5.19 rss_mib=48.67 peak_mib=61.80 fps=119.93 late=0
RESOURCE native first_ms=81.17 cpu_pct=5.90 rss_mib=48.64 peak_mib=61.78 fps=119.95 late=0
RESOURCE official first_ms=110.10 cpu_pct=8.75 rss_mib=73.25 peak_mib=88.42 fps=119.93 late=0
Hiyori.model3.json
RESOURCE official first_ms=108.55 cpu_pct=10.52 rss_mib=74.19 peak_mib=89.94 fps=119.94 late=0
RESOURCE native first_ms=83.04 cpu_pct=5.50 rss_mib=48.88 peak_mib=63.06 fps=119.95 late=0
RESOURCE native first_ms=84.11 cpu_pct=5.87 rss_mib=48.92 peak_mib=63.12 fps=119.92 late=0
RESOURCE official first_ms=110.95 cpu_pct=10.71 rss_mib=74.14 peak_mib=90.05 fps=119.96 late=0
Mao.model3.json
RESOURCE official first_ms=116.85 cpu_pct=13.08 rss_mib=59.86 peak_mib=75.80 fps=119.93 late=0
RESOURCE native first_ms=83.17 cpu_pct=7.57 rss_mib=34.03 peak_mib=48.09 fps=119.94 late=0
RESOURCE native first_ms=95.16 cpu_pct=7.37 rss_mib=34.00 peak_mib=48.05 fps=119.94 late=0
RESOURCE official first_ms=123.28 cpu_pct=15.14 rss_mib=59.81 peak_mib=75.70 fps=119.93 late=0
Mark.model3.json
RESOURCE official first_ms=75.39 cpu_pct=6.32 rss_mib=56.25 peak_mib=70.86 fps=119.93 late=0
RESOURCE native first_ms=63.53 cpu_pct=4.56 rss_mib=31.73 peak_mib=44.69 fps=119.93 late=0
RESOURCE native first_ms=65.17 cpu_pct=1.91 rss_mib=31.69 peak_mib=44.61 fps=119.93 late=0
RESOURCE official first_ms=78.19 cpu_pct=4.22 rss_mib=56.19 peak_mib=70.78 fps=119.93 late=0
Natori.model3.json
RESOURCE official first_ms=106.58 cpu_pct=13.13 rss_mib=58.69 peak_mib=74.61 fps=119.93 late=0
RESOURCE native first_ms=72.51 cpu_pct=2.70 rss_mib=33.56 peak_mib=47.28 fps=119.93 late=0
RESOURCE native first_ms=57.09 cpu_pct=3.70 rss_mib=33.53 peak_mib=47.22 fps=119.94 late=0
RESOURCE official first_ms=104.28 cpu_pct=8.93 rss_mib=58.73 peak_mib=74.58 fps=119.93 late=0
Ren.model3.json
RESOURCE official first_ms=103.79 cpu_pct=31.26 rss_mib=61.66 peak_mib=74.33 fps=119.98 late=22
RESOURCE native first_ms=68.63 cpu_pct=26.42 rss_mib=34.78 peak_mib=46.33 fps=119.98 late=0
RESOURCE native first_ms=73.62 cpu_pct=27.61 rss_mib=34.86 peak_mib=46.39 fps=119.96 late=0
RESOURCE official first_ms=108.11 cpu_pct=19.06 rss_mib=61.47 peak_mib=73.98 fps=119.97 late=3
Rice.model3.json
RESOURCE official first_ms=101.10 cpu_pct=3.66 rss_mib=74.73 peak_mib=89.66 fps=119.93 late=0
RESOURCE native first_ms=63.42 cpu_pct=2.09 rss_mib=49.14 peak_mib=62.20 fps=119.96 late=0
RESOURCE native first_ms=70.40 cpu_pct=2.25 rss_mib=49.16 peak_mib=62.22 fps=119.93 late=0
RESOURCE official first_ms=111.30 cpu_pct=4.01 rss_mib=74.91 peak_mib=89.62 fps=119.95 late=0
Wanko.model3.json
RESOURCE official first_ms=76.88 cpu_pct=1.78 rss_mib=44.12 peak_mib=46.73 fps=119.93 late=0
RESOURCE native first_ms=45.99 cpu_pct=2.02 rss_mib=19.56 peak_mib=20.66 fps=119.87 late=2
RESOURCE native first_ms=48.86 cpu_pct=2.24 rss_mib=19.55 peak_mib=20.64 fps=119.98 late=2
RESOURCE official first_ms=74.27 cpu_pct=1.97 rss_mib=44.11 peak_mib=46.73 fps=119.88 late=0
```

## Final 120 Hz

```text
Ren.model3.json
RESOURCE official first_ms=87.54 cpu_pct=33.68 rss_mib=61.56 peak_mib=74.08 fps=119.98 late=69
RESOURCE native first_ms=69.95 cpu_pct=25.55 rss_mib=34.92 peak_mib=46.39 fps=119.91 late=1
RESOURCE native first_ms=76.98 cpu_pct=27.10 rss_mib=34.89 peak_mib=46.36 fps=119.90 late=14
RESOURCE official first_ms=109.80 cpu_pct=35.48 rss_mib=61.47 peak_mib=73.98 fps=119.95 late=72
Wanko.model3.json
RESOURCE official first_ms=84.29 cpu_pct=4.90 rss_mib=44.08 peak_mib=46.66 fps=119.85 late=0
RESOURCE native first_ms=59.93 cpu_pct=4.45 rss_mib=19.47 peak_mib=20.55 fps=119.96 late=0
RESOURCE native first_ms=61.65 cpu_pct=3.64 rss_mib=19.45 peak_mib=20.52 fps=119.87 late=0
RESOURCE official first_ms=89.86 cpu_pct=4.30 rss_mib=44.09 peak_mib=46.69 fps=119.91 late=0
Haru.model3.json
RESOURCE official first_ms=102.48 cpu_pct=8.85 rss_mib=73.31 peak_mib=88.36 fps=119.87 late=0
RESOURCE native first_ms=79.89 cpu_pct=5.65 rss_mib=48.67 peak_mib=61.84 fps=119.91 late=0
RESOURCE native first_ms=77.91 cpu_pct=5.59 rss_mib=48.50 peak_mib=61.69 fps=119.95 late=0
RESOURCE official first_ms=107.25 cpu_pct=9.24 rss_mib=73.25 peak_mib=88.28 fps=119.89 late=0
kei_vowels_pro.model3.json
RESOURCE official first_ms=80.34 cpu_pct=7.51 rss_mib=56.86 peak_mib=71.59 fps=119.90 late=0
RESOURCE native first_ms=69.99 cpu_pct=4.29 rss_mib=31.98 peak_mib=45.23 fps=119.82 late=0
RESOURCE native first_ms=67.04 cpu_pct=4.60 rss_mib=32.02 peak_mib=45.20 fps=119.90 late=0
RESOURCE official first_ms=97.73 cpu_pct=8.04 rss_mib=56.80 peak_mib=71.62 fps=119.97 late=0
Hiyori.model3.json
RESOURCE official first_ms=110.46 cpu_pct=11.40 rss_mib=74.09 peak_mib=89.81 fps=119.91 late=0
RESOURCE native first_ms=85.63 cpu_pct=5.84 rss_mib=48.83 peak_mib=63.03 fps=119.89 late=0
RESOURCE native first_ms=86.73 cpu_pct=6.23 rss_mib=48.81 peak_mib=63.05 fps=119.90 late=0
RESOURCE official first_ms=112.72 cpu_pct=10.55 rss_mib=74.17 peak_mib=89.86 fps=119.89 late=0
Mark.model3.json
RESOURCE official first_ms=84.80 cpu_pct=6.79 rss_mib=56.14 peak_mib=70.66 fps=119.85 late=0
RESOURCE native first_ms=63.00 cpu_pct=4.01 rss_mib=31.61 peak_mib=44.58 fps=119.89 late=0
RESOURCE native first_ms=69.18 cpu_pct=3.99 rss_mib=31.59 peak_mib=44.55 fps=119.87 late=0
RESOURCE official first_ms=90.93 cpu_pct=6.66 rss_mib=56.17 peak_mib=70.70 fps=119.90 late=0
Mao.model3.json
RESOURCE official first_ms=125.31 cpu_pct=13.72 rss_mib=59.78 peak_mib=75.75 fps=119.85 late=0
RESOURCE native first_ms=96.80 cpu_pct=7.03 rss_mib=33.94 peak_mib=48.11 fps=119.85 late=0
RESOURCE native first_ms=98.42 cpu_pct=7.48 rss_mib=33.92 peak_mib=48.06 fps=119.86 late=0
RESOURCE official first_ms=127.63 cpu_pct=14.82 rss_mib=60.08 peak_mib=76.05 fps=119.87 late=0
Rice.model3.json
RESOURCE official first_ms=102.69 cpu_pct=12.72 rss_mib=74.41 peak_mib=89.17 fps=119.90 late=0
RESOURCE native first_ms=81.15 cpu_pct=6.08 rss_mib=49.05 peak_mib=62.09 fps=119.96 late=1
RESOURCE native first_ms=84.35 cpu_pct=6.86 rss_mib=49.12 peak_mib=62.17 fps=119.96 late=0
RESOURCE official first_ms=115.66 cpu_pct=10.92 rss_mib=74.33 peak_mib=89.17 fps=119.95 late=0
Natori.model3.json
RESOURCE official first_ms=100.54 cpu_pct=11.23 rss_mib=58.81 peak_mib=74.53 fps=119.87 late=0
RESOURCE native first_ms=73.77 cpu_pct=7.21 rss_mib=33.45 peak_mib=47.20 fps=119.92 late=0
RESOURCE native first_ms=76.37 cpu_pct=6.28 rss_mib=33.38 peak_mib=47.14 fps=119.85 late=0
RESOURCE official first_ms=100.32 cpu_pct=12.34 rss_mib=58.72 peak_mib=74.48 fps=119.89 late=1
```

## Final renderer

```text
Ren.model3.json
Cubism 836.58/963.25 2465.63/4462.75 3572.96/5531.29
FacetKit 427.12/652.04 876.62/3761.54 1575.21/4387.88
FacetKit 673.25/896.54 1513.33/3838.17 2449.63/4670.96
Cubism 842.46/982.12 2448.96/3559.33 3547.67/4562.71
MAE 0.0001 above8 0.0002%
Wanko.model3.json
Cubism 23.21/26.25 34.25/63.75 199.75/256.58
FacetKit 15.12/18.87 27.38/27.92 147.79/181.33
FacetKit 15.04/17.58 27.46/28.12 145.12/196.00
Cubism 22.92/27.38 27.37/28.04 157.67/177.75
MAE 0.0000 above8 0.0000%
Haru.model3.json
Cubism 58.46/76.63 110.75/280.46 274.63/465.62
FacetKit 37.83/40.75 91.58/106.79 267.25/302.96
FacetKit 38.21/40.12 90.42/101.50 269.46/317.29
Cubism 59.79/67.75 121.88/150.25 304.13/359.17
MAE 0.0000 above8 0.0000%
kei_vowels_pro.model3.json
Cubism 55.37/72.79 196.42/1476.75 374.71/1668.83
FacetKit 28.42/39.21 47.42/78.92 202.46/317.04
FacetKit 26.88/38.71 40.33/52.29 189.88/289.13
Cubism 52.08/72.00 66.37/96.79 233.33/312.92
MAE 0.0007 above8 0.0001%
Hiyori.model3.json
Cubism 78.21/90.46 150.87/283.25 358.87/492.42
FacetKit 34.83/45.58 91.25/108.38 251.29/291.50
FacetKit 38.00/42.37 89.42/106.13 270.58/310.58
Cubism 75.67/84.25 145.12/201.29 360.96/461.21
MAE 0.0000 above8 0.0000%
Mark.model3.json
Cubism 35.79/42.83 72.88/165.87 246.46/357.83
FacetKit 18.58/21.25 45.75/54.12 200.25/237.17
FacetKit 18.42/19.92 43.29/52.08 200.67/226.54
Cubism 36.04/38.42 69.92/102.46 245.08/277.88
MAE 0.0000 above8 0.0001%
Mao.model3.json
Cubism 124.17/143.08 134.00/155.75 398.87/448.08
FacetKit 67.63/76.21 66.87/73.46 282.33/319.83
FacetKit 67.17/69.17 68.25/73.79 281.92/303.37
Cubism 124.21/143.12 131.88/153.50 392.58/439.29
MAE 0.0006 above8 0.0019%
Rice.model3.json
Cubism 89.13/101.46 103.92/127.46 332.67/368.67
FacetKit 45.46/48.67 45.50/53.37 233.54/286.50
FacetKit 45.50/47.29 45.38/51.54 234.33/254.75
Cubism 86.04/95.04 97.58/127.25 311.58/358.75
MAE 0.0002 above8 0.0008%
Natori.model3.json
Cubism 95.50/109.96 111.38/137.12 346.79/417.54
FacetKit 50.83/57.54 40.54/44.25 234.00/300.50
FacetKit 50.83/56.96 40.33/44.75 236.08/316.46
Cubism 95.67/101.75 110.62/133.54 344.63/379.33
MAE 0.0000 above8 0.0000%
```
