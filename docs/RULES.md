# Rules that change by year

A season is named by its first year: 2019 is 2019/20. After 2026/27 the last known rules carry on. The code is in `src/12-rules.js` unless another file is named; the cup rules are in `src/47-cups.js` and set out in `docs/plan/PLAN.md`.

| Rule | Season(s) | What the game does | Source |
|---|---|---|---|
| Ballon d'Or name and vote | to 2015 / from 2016 | "FIFA Ballon d'Or", 23 names, captains, coaches and journalists / "Ballon d'Or", 30 names, journalists | Wikipedia: FIFA Ballon d'Or, 2016 Ballon d'Or |
| Ballon d'Or period | from 2021/22 | judged August to July, given in the autumn; before that the calendar year, given in January | Wikipedia: Ballon d'Or |
| Ballon d'Or cancelled | 2020 | not given | Wikipedia: Ballon d'Or |
| Golden Boy | from 2003 | under 21, top divisions, one win per player | Wikipedia: Golden Boy (award) |
| Golden Boy final list | to 2022 / from 2023 | 20 / 25 names | club announcements for 2020 to 2022 (20); PSG and FC Barcelona announcements for 2023 (20 ranked plus 5 wild cards) |
| Kopa Trophy | from 2018, not 2020 | under 21, 10 names, can be won again | UEFA.com; voted by former Ballon d'Or winners |
| Yashin Trophy | from 2019, not 2020 | goalkeepers, 10 names | Wikipedia: Yashin Trophy (journalists' jury) |
| Summer tournaments | 2020 / 2021 | no tournament / Euro 2020 played | UEFA |
| World Cup in winter | 2022/23 | November and December, with a break in the league | FIFA |
| World Cup size | from 2026 | 48 teams, adds a round of 32 | FIFA |
| Nations League | from 2018 | before that, friendlies | UEFA |
| Covid stop | 2019/20 | stops in March, restarts in June behind closed doors | league announcements |
| Leagues ended early | 2019/20 | Ligue 1 and 2 (28 games), Ligue 3 (25), League One (35), League Two (37), settled on points a game | Wikipedia season pages; Sky Sports for League One and Two |
| No crowds | restart 2019/20 and all of 2020/21 | no home advantage | league announcements |
| Substitutes | to restart of 2019/20 | 3 | IFAB |
| Substitutes | restart 2019/20 | 5 everywhere | IFAB temporary amendment |
| Substitutes, Premier League | 2020/21, 2021/22 / from 2022/23 | 3 / 5 | Premier League shareholder votes |
| Substitutes, EFL | 2020/21 before and after 20 November 2020 / 2021/22 / from 2022/23 | 3, then 5 / 3 / 5 | Sky Sports and EFL statements |
| Substitutes, other leagues | from 2020/21 | 5 | league announcements |
| Europe in one leg | 2019/20 | Champions League and Europa League finish from the quarter-finals as single matches | UEFA |
| Away goals in Europe (`47-euro.js`) | to 2020/21 | counted | UEFA |
| European format (`47-euro.js`) | from 2024/25 | league phase of 36; before that groups | UEFA |
| Europa League size (`47-euro.js`) | to 2020/21 | 48 clubs, then 32 | UEFA |
| Conference League (`47-euro.js`) | from 2021/22 | exists | UEFA |
| European places (`data/euro.json`) | every season | each country's real number of places | Wikipedia season pages |
| Cups and super cups (`47-cups.js`) | 2013 to 2026 | entry, legs, replays, extra time | see `docs/plan/PLAN.md` |

## Play-offs (`src/47-playoffs.js`)

Source: the English Wikipedia page of each season and competition.

| Division | Season(s) | Who plays | How |
|---|---|---|---|
| Championship | to 2025/26 | 3rd to 6th for one place | semi-finals over two legs, one final; extra time, penalties |
| Championship | from 2026/27 | 3rd to 8th | 5th v 8th and 6th v 7th one match, then as before |
| League One / League Two | every season | 3rd to 6th / 4th to 7th | as the Championship to 2025/26 |
| Bundesliga, 2. Bundesliga | every season | 16th v third of the division below | two legs; away goals to 2020/21 |
| Ligue 1 | 2016/17 | 18th v 3rd of Ligue 2 | two legs |
| Ligue 1 | from 2017/18, not 2019/20 or 2022/23 | 4th v 5th of Ligue 2, winner at 3rd, winner v 3rd from bottom of Ligue 1 | one match, one match, two legs |
| Ligue 2 | from 2016/17, not 2019/20, 2022/23, 2023/24 | 3rd from bottom v 3rd of Ligue 3 | two legs |
| La Liga 2 | every season | 3rd to 6th | two legs twice; level after extra time, the better placed goes up |
| Primera Federación, each group | every season | 2nd to 5th | as La Liga 2 |
| Serie B | every season | 3rd to 8th | 5v8 and 6v7 one match, then two legs twice; the better placed goes through when level (in the final only if ahead on points) |
| Serie B, cancelled | to 2016/17 / from 2017/18 | 3rd is 10 / 15 points ahead of 4th | 3rd goes up |
| Serie A | from 2022/23 | 17th and 18th level on points | one match at a neutral ground |

Where the game differs: no play-off where there is no division below (Serie B's, League Two's, 3. Liga's and Ligue 3's relegation); Serie B clubs outside the points margin give their opponent a bye; before 2021/22 the third tier in Spain keeps today's two groups.

## Not by year (the game differs from real life)

- **League sizes** are today's in every season. Real examples: Ligue 1 had 20 clubs to 2022/23, Ligue 2 had 20 to 2023/24, Serie B had 22 to 2018/19. The data holds only today's number of clubs for each country.
- **Spain's third tier** is today's two groups of 20 in every season. Before 2021/22 it had four groups of 80 clubs, and 102 in 2020/21.

## Names by season

| Competition | Names, from the season beginning |
|---|---|
| League Cup | Capital One Cup 2013, EFL Cup 2016, Carabao Cup 2017 |
| EFL Trophy | Johnstone's Paint Trophy 2013, Checkatrade Trophy 2016, Leasing.com Trophy 2019, Papa John's Trophy 2020, Bristol Street Motors Trophy 2023, Vertu Trophy 2024, Jersey Mike's Trophy 2026 |
| Conference League | Europa Conference League 2013, Conference League 2024 |
| Ligue 3 | Championnat National 2013, Ligue 3 2026 |
| Primera Federación | Segunda División B 2013, Primera División RFEF 2021, Primera Federación 2022 |

## Less certain

- The season the Serie B margin went from 10 to 15 points; the game uses 2017/18.
- Away goals in Spain's play-offs before 2021/22; the game does not count them.

- The Golden Boy counts before 2020 (20 names) come from undated announcements, not from a source for each year.
- The points-a-game method for League One and Two comes from news headlines, not the league's own statement.
- The Summer tournament, World Cup, Nations League, Europe and IFAB rows name the governing body; those pages were not re-read for this table.
