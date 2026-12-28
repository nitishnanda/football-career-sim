# Football Career Sim: build plan

> **For Claude:** work through this top to bottom. The decisions are made, so don't re-investigate or redesign. Part 1 and Part 2 are finished code in `docs/plan/patches/`: apply, check, push. Part 3 (the iPhone app) is a spec to build from. If something here clashes with what Nitish says in chat, he wins.

**Goal:** a realistic football career sim that runs on the website now and becomes a native iPhone app with Liquid Glass.

**Base commit:** `b433d18` (main, 10 Nov 2026). **Written:** 23 Dec 2026.

| Part | What | State |
|---|---|---|
| 1 | Realism and speed (patches 0001-0008, 0011) | Code written, tested on a copy |
| 2 | Club logos and repo tidy-up (0009, 0010) | Code written, tested on a copy |
| 3 | iPhone app | Spec only. No Swift has been written or compiled |
| 4 | The website's remaining features in the iPhone app | Tasks 10 to 14 with 11b, in order |
| 5 | Eight PRs: bugs, Season tab, U18s, real European and domestic cups | In progress |

## Rules for every part

- Work on a branch and open a PR. Never push to `main` directly: a push to main publishes the website.
- Vanilla JS, no new dependencies. All randomness goes through `R(key)`; league draws use a key containing `|L|`, the player's own use `|P|`. Never `Math.random()`.
- Save data must stay readable: new fields need a safe default when missing. Never `delete` a field from a player or club, set it to `null` (deleting makes the engine slow).
- After any engine change run all three:

```bash
node test/ui-smoke.js        # ends "UI smoke OK"         (1-3 min)
node test/realism.js 4 12    # ends "All checks passed"   (about 1.5 min)
node test/offers.js          # ends "OFFERS OK"
```

---

# Part 1 and 2: apply the patches

- [ ] **Step 1.** Put this folder at `docs/plan/` in the repo, then:

```bash
git checkout -b realism-and-logos
git am docs/plan/patches/*.patch
```

One "trailing whitespace" warning is harmless. If main has moved and a patch conflicts, run `git am --3way`; if that fails, make that one change by hand from the matching section below.

- [ ] **Step 2.** Run the three checks above, and once with logos on: `LOGOS_TEST=1 node test/ui-smoke.js`.
- [ ] **Step 3.** `python3 scripts/build.py`, commit the rebuilt `dist/index.html`, push, open the PR.
- [ ] **Step 4.** After it is merged, open the site on a phone. Check the Premier League table shows logos and fits the screen without scrolling to reach Pts.

**Measured before and after** (4 careers of 12 seasons each, same seeds):

| Check | Before | After | Real football |
|---|---|---|---|
| Premier League champions, points | 80.5 | 89.1 (other seeds 85-88) | 85 in 2025/26, 80-100 over 2010-20 |
| Goalkeepers in the early Ballon d'Or top five | 3.0 | 0 | about 0 |
| Early Ballon d'Or leader ends in the top ten | 35% | 52% | no data, target 45%+ |
| Moves by players 30+ | 51% | 24% | average age when signed is about 25 |
| Moves inside one country (top five leagues) | 20% | 50% | no exact figure, target 38-65% |
| Players moving twice inside two summers | 51 a summer | 0 | rare |
| Line-ups with two left or two right wide players | 44% | 3% | rare |
| Speed | 1x | about 2x | |

## What each patch does, and why

Read a section only if its patch will not apply or a number needs changing.

### 0001 Realism test
`test/realism.js [careers] [seasons] [seed]`. Simulates careers with a passive keeper and compares 26 numbers with target ranges in the `C` table. Exits 1 on a failure. On the old code it fails 9 checks. Do not widen a range to make it pass; fix the engine.

### 0002 Speed
- **Cause:** `delete p.ovf` turned every player into a slow object, and `ratingFast` rebuilt the same weights for each of 30+ players a match.
- **Fix:** `p.ovf=null`; `addPlayer` lists every field up front; `fastModel(pos)` works out the rating weights once per position (`src/31-lines.js`).
- **Proof:** three seasons gave identical results, goals, ratings and stats to the old code.

### 0003 Weird teams doing well
- **Cause:** each club has a system effect (`c.ea` attack, `c.ed` defence). `rollWorld` multiplied it by 0.7 every summer and nothing put it back, so after five years every club was the same apart from its players. PL champions fell from 85 points in season 1 to about 78.
- **Fix:** `rollEffects(g)` in `src/20-world.js`. The effect drifts toward `keep x its starting value + st x club strength against the division average`, plus noise, then is centred per division. Relegation or promotion keeps 35% of it.
- **Dials (`EF`):** `rho .75` how slowly it changes, `keep .6`, `st .026` big-club advantage, `sd .035` and `both .03` noise.
- **If champions are too weak:** raise `st` by .004. **Too many surprise teams:** lower `sd` and `both`.

### 0004 Weird transfers
- **Causes:** (1) contracts ended a year early, so players left free with a year to go; (2) released players over 30 went to a random weaker club in any country; (3) nothing stopped a player moving every summer; (4) no rivalries or borders; (5) benched stars never left.
- **Fix:** rewritten `summerWindow` and `releaseVeterans` in `src/48-world-life.js`:
  - Nobody moves within two summers of joining (`p.jn` = season joined).
  - 27 rival pairs in `RIVALS` almost never trade.
  - Clubs in the third tier and below only shop in their own country.
  - A regular only leaves for a clear step up. A club's star goes to a near-equal 20% of the time, a player rated 88+ 5%.
  - Good players aged 21-30 stuck third in line can step down a level.
  - Released veterans join a club near their level where they would play, usually in the same country.
  - 12% of expiring deals under 31 are run down, so they can leave free.
- **Dials (`TW`):** `home` same-country pull, `age` penalty per year over 26, `key` chance a star is sold sideways, `out` chance a benched player goes, `rival`.

### 0005 Left and right
- **Cause:** `pickXI` took the two highest-rated wingers or full-backs and ignored their side.
- **Fix:** `flankPair(list)` in `src/30-match.js` picks one per side. Someone plays on the wrong side only if he is more than `SWAPM` (4) points better. Clubs also buy for the missing side. Nitish's player now competes for the shirt on his own flank only (`selData`).

### 0006 Ballon d'Or
- **Causes:** (1) flat position bonuses (keeper +11, centre-back +5) counted in full after four games; (2) the percentages used a scale tied to the leader's score, so they were most certain in October and vague in May; (3) three screens used three different formulas.
- **Fix:** position bonuses build up over 30 games. `race()` blends reputation (`repScore`) with form, and form takes over as the season goes on. Players need half the games so far. `bdoOdds(rows,n)` is the only formula for percentages: always use it. Scores above 55 are squeezed so one freak season doesn't run away. Repeat winners lose 8% for each win in a row and 2% for each win overall.
- **Still possible:** one player winning five or six across a career. That is a Messi, not a bug.

### 0007 Midfielders and wingers who never scored
- **Cause:** creative styles were marked down twice, once for low shooting and again by the style's goal multiplier `gm`. A Classic No.10 got about 30% of a normal attacking midfielder's goals.
- **Fix:** `gm` in `src/11-arch.js`: Traditional Winger 2.3, Flashy Winger 1.3, Classic No.10 1.25, Dribbling Ten 1, Deep-Lying Playmaker .6, Box-to-Box .95, Advanced Creator .85.
- **Note:** these are judgement calls, not fitted to data. Classic No.10 still looked low in a small sample (4 seasons). If Nitish says it feels low, raise it to 1.6.

### 0008 The world got old
- **Cause:** no one left the game before 34, so there was no room for kids. Under-25s in the top five leagues went from about 1,350 to 590 by year eight.
- **Fix:** `trimSquad` lets each club release up to three fringe players aged 25+ each summer, and 72% of replacements are academy kids. Under-25s settle at about 48%.

### 0009 Club logos
- `scripts/logo_ids.py` writes `data/logos.json` (club name to API-Football id, all 324 found). Rerun it if the club list changes.
- Images load straight from `https://media.api-sports.io/football/teams/{id}.png`. No image files go in the repo.
- `crestN(name,size)` for badges, `logoS(name)` for tables. If an image fails, the initials show.
- **Off switch:** `LOGOS=0 python3 scripts/build.py`. For the live site, add `LOGOS: '0'` as `env` on the Build step in `.github/workflows/pages.yml`.
- **Logos on the public site is Nitish's decision.** The badges belong to the clubs. If anyone asks for them to come down, use the switch. They must be off in any App Store build.

### 0010 Tidy-up
Stops tracking `data/*.log` and compiled Python. Keep `world_wiki.json`, `world_before_profiles.json` and `apif_extra.json.tried`: scripts read them.

### 0011 Offers to your own player
- **Cause:** two of the four offers came from clubs picked at random, so a Liverpool regular could hear from a German second-division side.
- **Fix:** in `makeOffers`, the two biggest interested clubs plus two near his level, 2.5 times likelier from the same country. No foreign second-tier clubs for a top-flight player. Rivals rarely call.

---

# Part 3: the iPhone app

Not started. Build in this order, one PR per task. Each task ends with simulator screenshots for Nitish to look at.

**Look:** match `docs/plan/mockup/` (Main = Season tab). Copy layout, spacing and wording from those files. They already use initials for badges and hand-drawn icons: use SF Symbols instead.

**Decisions**

| Topic | Decision |
|---|---|
| Language | SwiftUI for every screen. The JS engine is reused, not rewritten |
| Minimum iOS | 26.0 (first version with Liquid Glass). Build with Xcode 27 |
| Project file | XcodeGen: `ios/project.yml`. Never commit the `.xcodeproj` |
| Running the engine | A hidden `WKWebView`, **not** `JSContext`. Apps get no JIT in `JSContext`; with JIT off, a season took about 4 times longer in testing |
| Web view address | `loadHTMLString(html, baseURL: URL(string: "https://game.invalid"))`. There is an open WebKit report that iOS 27 drops JIT on `http://` pages, so it must be `https` |
| Saves | Files in Application Support, written by Swift. Not web storage |
| Glass | Only on the tab bar, the bar above it and toolbar buttons, all system-drawn. Never on cards |
| Theme | One theme. No club colours, no light mode |

**Theme (`ios/App/Theme.swift`)**

| Use | Value |
|---|---|
| Background | black |
| Card | `#1C1C1E`, corner radius 26, padding 16 |
| Badge and fill | `#3A3A3C` |
| Divider | `#48484A`, 0.5 pt |
| Secondary text | `#A1A1A8` |
| Accent, only on things you can tap or that are active | `#FF9F2E` |
| Win / draw or loss | white filled circle / dark circle |

Use system fonts and Dynamic Type. Numbers use `.monospacedDigit()`. Every tap target is at least 44 pt.

### Task 1: engine bridge (plain JS, can be fully tested here)

**Files:** create `src/56-bridge.js`, `scripts/build_engine.py`, `test/bridge.js`.

- [ ] `src/56-bridge.js` defines `const GAME={start(o),act(name,data),view(name,params),save(),load(text)}`. All return plain JSON values and never HTML.
  - `start(o)` calls `newCareer(o)`; `o` = `{name,nat,pos,side,arch,foot,ht,frame,tier,startYear}`; `view('choices')` lists what each can be.
  - `act` allows only these names, mapped to the existing functions in `src/60-main.js`: `yr, next, blk, ssn, cont, acad, sign, focus, acc, rej, ctr, push, ask, cons, rein, reinx, read`. `read` takes the id of a message or `all`. Anything else throws `Unknown action`.
  - `save()` returns `packSave(JSON.stringify(ST,trimNum))`. `load(text)` returns true or false and runs `migrate` then `upgradeSave`.
- [ ] `view(name)` returns:
  - `season`: `{phase, pending, when, league, player:{name,club,clubId,pos,age,ovr,role}, last:{home,homeId,away,awayId,comp,hg,ag,rating,goals,assists,minutes,title,status,scorers:[{home,text}],you,report}|null, fitness, stats:{apps,goals,assists,avg}, focus, focuses:[{name,options:[{key,label}]}], recent:[{opp,oppId,comp,home,gf,ga,result,rating,goals,assists,note,report}], table:[{pos,club,clubId,p,gd,pts,me}], next:{opp,oppId,home,comp,date}|null, unread, news:[{kind,text,when}]}`. `unread` counts the messages, and `news` has the headlines, newest first. `when`, `fitness`, `title`, `status`, `scorers`, `you` and `note` are ready-to-show text, such as "2032/33 · Matchday 10 of 38" and "You came on for 24 minutes"
  - `match` with `{key}`, the `report` of `last` or of a line of `recent`, or without one for the last match: `{score, ticks:[{at,label}], on:{from,to}|null, events:[{at,minute,kind,home,title,text,score,me,assisted}], best:{name,rating,me}|null, verdict:{name,text}|null, warnings:[…], breakdown:{rows:[{label,score,shown,sum,points}],extra,kept,rating}|null, teams:[{name,clubNo,clubId,home,men:[{id,name,pos,job,sub,rating,text,did,me}]}], stats:[{label,home,away,share}]}`. Null when the match is no longer kept (the last 40 are). `score` has the fields of `last`. `at`, `from` and `to` run from 0 to 1 along the match, stoppage time included, and `kind` is goal, on or off. `me` is my goal or one I set up, which `assisted` tells apart. `did` is the "1 goal · 1 assist" my `text` starts with, null when there is none and for everyone else
  - `inbox`: `{unread, messages:[{id,kind,from,title,text,when,unread}], decisions:[{text,when}]}`, newest first. `kind` is club, national, medical or agent, and `decisions` are the last 30 past decisions. Offers are in `pending`, not here. `message` with `{id}` gives one message, or null
  - `team`: `{club, clubNo, clubId, summary, manager, board, ground, spot:{verb,men:[{id,name,full,me,ovr,avg,goals,starts}]}|null, formation, xi:[{id,name,short,pos,job,side,line,ovr,me}], squad:[…], stats:[{label,value}], scorers:[{id,name,value,me}], assists:[…], fixtures:[…]}`. `spot` is you and the man in your place, whoever starts first. `xi` runs from the attack (`line` 0) to the goalkeeper, left to right. `summary`, `verb` and each fixture's `note` are ready-to-show text, and `job` is the position in full for VoiceOver. `fixtures` has the club's own matches only, oldest first, each with `oppNo`
  - `league` with `{lg,tab,round}`: `{leagues:[{id,name,country,tier}], table, matches, leaders:{goals,assists,rating}, cup, race:[{name,club,pct}], young:[…]}`. `race` uses `bdoOdds`. `young` is the Young Player race and has the same fields: `pct` is null after the first ten in `race`, and after the first eight in `young`.
  - Every player and club on `team` and `league` opens a page below: `id` is a player's number (null for your own), `clubNo`, `homeNo`, `awayNo` and `oppNo` a club's (null for an opponent not drawn yet), and a line of `cups` has `club:{id,name}` when it names one. `clubId`, `homeId`, `awayId` and `oppId` are the numbers of the logos.
  - `career`: `{when, name, about, ovr, peak, style, value, peaks:[{key,label,from,to}], attributes:[{key,label,value,parts:[…]}], curve:[{age,ability}], contract:{until,wage}, trophies:[…], keeper, club:LINE+{since}, country:{name,caps,goals,assists,cleanSheets,avg,since}, seasons:[{…,cleanSheets,groups:[{name,rows:[LINE]}]|null}]}`. A `LINE` is `{name,apps,goals,assists,cleanSheets,minutes,avg,won,drawn,lost}`, with null for what was not saved. `since` is the season the detail starts from, or null when nothing is missing. `groups` is null when only the season's totals were kept. `when` ("2032/33 · Season 7") and `about` ("Striker · Poacher · Age 21") are ready-to-show text. `peak` is the best rating so far, `style` is null until the coaches report on a random style, `value` is ready-made text and `peaks` are the age ranges from `peakWindows`. `trophies` is `[{key,name,kind,count,won:[{league,seasons:[…]}]}]`, the biggest first: `kind` is trophy (the team) or award (his own), `key` picks the icon, and `league` is null unless it is an award every league has. Nothing here may give away the hidden potential (`me.pa`), so `value` leaves out the premium the engine adds for it.
  - `stats` with `{of}` (`club` or `country`): `{keeper, since, total:LINE, sections:[{key,title,rows:[LINE],before:LINE|null}], records:[{label,value,text}]}`. `before` is what came before `since`, in one line. `records` has ready-to-show text and is empty for the country.
  - `search` with `{q}`: `{players:[{id,name,pos,job,age,club,clubId,ovr,text,me}], clubs:[{id,name,clubId,league,pts,text}]}`, at most 20 of each. `id` is the game's own number and opens the pages below; your own player has none.
  - `browse`: `{summary, countries:[{key,name,text}], europe:[{key,name,text}]}`, what Search shows before anything is typed. `europe` is empty until a season has started.
  - `place` with `{key}` from `browse`: `{name, groups:[{name,clubs:[{id,name,clubId,text,me}]}]}`, a group for each division in the order of its table. A European competition has one group without a name.
  - `player` with `{id,name}`, or without an id for your own: `{id, name, me, summary, club:{id,name,clubId,text}, stats, more, facts, attributes}`, the last four as `[{label,value}]`. Null when he is gone or the number now belongs to someone with another name. Attributes and value are worked out without the hidden potential, so for young players they can differ a little from the website.
  - `club` with `{id}`: `{id, name, clubId, summary, me, stats, facts, next:[{id,name,clubId,home,text}], results:[{id,name,clubId,home,gf,ga,result,text}], squad:[{id,name,pos,job,ovr,text,me}]}`. `next` and `results` are league matches only.
  - `pending`: whatever is waiting for a choice (academy, training, review, offers), with ready-to-show text. For offers, each option's `canAccept`, `canReject`, `canCounter`, `canPush` and `canAsk`, and `canAdvise`, say which buttons to show.
  - `choices`: `{nations, positions:[{key,label,sides,styles}], feet, builds, height:{from,to}, talents, eras, defaults}`, each list as `[{key,label,text}]`. The only view that works before a career exists.
  - `start` and `act` return `{phase,pending,note}`. `note` says what came of the action, or is null.
  - `clubId` is the API-Football id from `REAL.logos`, or null.
- [ ] `test/bridge.js` plays three seasons through `GAME` only. It asserts every view survives `JSON.parse(JSON.stringify(v))`, contains no `undefined`, `NaN` or `<`, and that save, load and one more match works. Add it to `pages.yml` next to the smoke test.
- [ ] `scripts/build_engine.py` writes `ios/App/engine.html`: the data plus `src/00` to `src/49`, `54-pack.js`, `55-migrate.js` and the bridge. First move `migrate` (now in `src/50-ui.js`) and `upgradeSave` (now in `src/55-saves.js`) into that new file, so no browser code comes with them. Add `ios/App/engine.html` to `.gitignore`.

### Task 2: app shell

**Files:** create `ios/project.yml`, `ios/App/FootballCareerApp.swift`, `Engine.swift`, `Theme.swift`, `RootView.swift`, `SaveStore.swift`, `.github/workflows/ios.yml`.

- [ ] `Engine` is a `@MainActor @Observable` class that owns the web view. `func call<T: Decodable>(_ fn: String, _ args: [String: Any]) async throws -> T` uses `callAsyncJavaScript` with arguments (never build JS from strings), and returns JSON text decoded in Swift.
- [ ] Keep the web view in the window at 1x1 behind the content, or iOS may pause it. If it crashes (`webViewWebContentProcessDidTerminate`), reload the engine and the last save.
- [ ] While `ssn` runs, disable the buttons and show progress. Sim one block at a time with `blk` so it can update.
- [ ] `RootView`:

```swift
TabView(selection: $tab) {
  Tab("Season", systemImage: "soccerball", value: .season) { SeasonView() }
  Tab("Team", systemImage: "tshirt", value: .team) { TeamView() }
  Tab("League", systemImage: "trophy", value: .league) { LeagueView() }
  Tab("Career", systemImage: "chart.line.uptrend.xyaxis", value: .career) { CareerView() }
  Tab(value: .search, role: .search) { SearchView() }
}
.tint(Theme.accent)
.tabBarMinimizeBehavior(.onScrollDown)
.tabViewBottomAccessory { NextMatchBar() }
.preferredColorScheme(.dark)
```

- [ ] `NextMatchBar` shows the opponent, home or away, and matchday, with play (`next`) and skip (`blk`). Read `tabViewBottomAccessoryPlacement` and show just the opponent and play when it is `.inline`. On iOS 27 the Search tab sits in the bar with the others. That is what we want, so don't add the `.prominent` role.
- [ ] `SaveStore` writes to a temporary file then swaps it in: 1.5 seconds after the last action or after 10 seconds of non-stop playing, and straight away at the end of a season and when the app goes to the background. Keep the last three saves. Also offer import and export, so a website career can be moved over.
- [ ] `ios.yml`: `runs-on: xcode-27`. Run `build_engine.py`, `xcodegen generate`, then `xcodebuild` for the simulator. Launch with `-demo -tab <name>`, take a screenshot of each tab with `xcrun simctl io booted screenshot`, and upload the pictures only, not the app.
- [ ] **Done when:** CI is green, there are five screenshots, and a demo career plays ten matches in a UI test.

### Tasks 3 to 8: screens

One PR each, in this order. Each view reads one `view(...)` and sends `act(...)`. No game logic in Swift.

| Task | Screen | Mockup | Must include |
|---|---|---|---|
| 3 | Season | `Main`, `Scrolled` | Last match, your season, training focus menu, recent matches, table |
| 4 | Decisions | none, use sheets in the same style | Create player, academy choice, block review, offers with accept, reject, counter |
| 5 | Team | `Team` | You against the man in your spot, pitch, squad, stats, fixtures |
| 6 | League | `League` | Title menu to switch league; Table, Matches, Leaders, Cups |
| 7 | Career | `Career` | Rating ring, attributes that open, peak chart (Swift Charts), contract, trophies, seasons |
| 8 | Search | `Search` | `.searchable`, browse by country, player and club pages |

- [ ] `ClubBadge(name:clubId:)` shows initials, with the logo from the same address as the website on top. A `ShowLogos` Info.plist flag controls it: on for personal builds, off for the App Store.
- [ ] For each screen, take screenshots at the default text size and at the largest accessibility size. Check nothing is cut off, and that VoiceOver reads each row as one item.

### Task 9: onto the phone

- [x] Needs a Mac with Xcode 27. Free Apple ID: works, but the app stops after 7 days until it is installed again. TestFlight or the App Store: 99 USD a year.
- [ ] Before any App Store build: `ShowLogos` off, and get proper advice on using real player and club names.

---

# Part 4: the website's remaining features, in the iPhone app

One branch and one PR per task, in this order. Stop after each PR and wait for Nitish. Don't merge.

**Rules**

- The website's code decides what each one shows. The app's theme and native iOS components decide how it looks.
- Never show hidden potential.
- Each PR adds tests, passes all the game checks and all the iPhone tests on Nitish's Mac (don't wait for GitHub's Macs), and comes with screenshots at the normal and the largest text size.

### Task 10: match report

- [ ] Opens from the last match and from every recent match on the Season tab.
- [ ] A timeline of the goals and of my time on the pitch, both line-ups, the team stats with xG, and how my rating was built up.
- [ ] Bridge: `match` with `{key}`. `last` and `recent` on `season` carry the key as `report`.

### Task 11: inbox and news

- [ ] The website's messages, with the unread count, and its headlines.
- [ ] Bridge: `inbox`, `message` with `{id}`, the action `read`, and `unread` and `news` on `season`.

### Task 11b: fuller career stats

Comes before Task 12 (added 26 December 2026).

**Save**

- [ ] For every season, my stats per competition: apps, starts, goals, assists, clean sheets, minutes, rating and W/D/L. Club and country separately; country also by calendar year.
- [ ] For club matches, running totals by opponent, by manager (whoever was in charge at the time) and by home, away or neutral ground.
- [ ] For the records: debut, first goal, hat-tricks, most goals in a match, longest scoring streak, player of the match count.
- [ ] Totals only, never every match. An old save gets the current season from its match log. Nothing is made up for the seasons before that.

**Show**, on the Career tab, in this order: player, attributes, peaks, contract, trophies, Club career, My country, Season by season.

- [ ] Club career: apps, goals, assists, minutes, average rating. Opens a sheet: by club, competition, manager, opponent (by goals plus assists, top 10 with "Show all"), home and away, records.
- [ ] My country: opens a sheet by competition and by year.
- [ ] Season by season: a season opens in place and shows each competition.

**Rules**

- Every row of a breakdown has W/D/L where it was recorded. Where detail was not saved, show the totals there are and the season the breakdown starts from.
- Goalkeepers see clean sheets in place of goals and assists, and no scoring records.
- Youth matches do not count in the club totals.
- Compact tables at the normal text size; at large sizes each row's stats go under each other.
- The breakdowns add up to the totals wherever the detail is complete (tested in `test/bridge.js`).
- Bridge: `stats` with `{of}`, and `club`, `country` and `seasons` on `career`. The engine side is `src/41-career-stats.js`.

### Task 12: shot map, touch map and radar

- [ ] The season's shot map, on the Season tab: all club shots, or those from the box, from outside and headers, with goals and the share scored.
- [ ] The touch map of a match, in its report.
- [ ] The radar is the website's Ballon d'Or radar (decided 26 December 2026), not a chart of attributes: goals and assists in the Ballon d'Or race on the League tab, and my own place when I am not in the first five.
- [ ] Bridge: `shots` on `season`, `touches` on `match`, and `rank`, `goals` and `assists` in `race` on `league`. The website and the app share `src/42-maps.js`, which works out the places.

### Task 13: Young Player race and a trophy grid

- [ ] The Young Player race, next to the Ballon d'Or race.
- [ ] A grid in place of the Trophies list on the Career tab. No drawn trophies.
  - One tile for each trophy won: an icon, the count (×5) and the name. Never the same trophy twice, and none that was not won.
  - Two sections, Team and Personal, each with its total.
  - Every league title and cup has its own tile. Awards of the same kind, such as the Golden Boot, share one across leagues.
  - Ordered by prestige, biggest first.
  - Tapping a tile shows the seasons, and the league where it matters.
  - Three columns, and one at the largest text sizes. An empty career still says "Nothing won yet".
- [ ] Bridge: `young` on `league`, and `key`, `won` and the order of `trophies` on `career`. The website and the app share `youngRace` in `src/40-career.js`.

### Task 14: several save slots

- [ ] More than one career on the phone. The career that is already there must survive the update.

---

# Part 5: eight PRs (27 December 2026)

Tick items off as they land. Each PR branches from the one before: `app-bugs`, `game-bugs`, `season-tab`, `u18-team`, `euro-clubs`, `euro-formats`, `conference-league`, `domestic-cups`. Nothing is merged and the app on Nitish's iPhone is not touched.

## Before starting

- [x] Save this prompt as a checklist in `docs/plan/PLAN.md` and tick items off.
- [x] Check that `/Users/nitishnandakumar/Downloads/archive 2` (used by `scripts/build_historical.py`) still exists and covers leagues such as Portugal, Netherlands, Belgium, Turkey, Greece, Scotland, Denmark, Ukraine and Russia. If not: say so, do PRs 1 to 4, then stop. **Result, 27 December 2026: it exists and has all nine leagues for every season from 2012/13 to 2025/26.**
- Build the 8 PRs in order from the latest main, each branched from the one before. Other sessions work in this repo: use our own git worktree and simulator, and don't touch their branches. Don't merge anything, and don't touch the app on the iPhone.

## Rules for every PR

- The existing save must still load. A season already under way finishes in its old format, and new formats and competitions start the season after.
- Keep the app's current look: one theme, with lime only on things that are active or can be tapped.
- Another session is redesigning the Career tab, so only change `CareerView.swift` where an item below needs it.
- Find the cause of each bug before fixing it. Add a test for every game change.
- Run only affected tests while working, all on the Mac. Run all game checks and the full iPhone suite twice: after PR 4 and after PR 8.
- Only one simulator open at a time, shut down when it is not in use. If memory gets low again, stop and say so straight away instead of waiting on slow tests.
- The full iPhone suite after PR 4 must cover the redesigned Career tab (#25) too.
- After PR 4, send a report and screenshots of every new screen at normal and largest text size. Then carry on without waiting, and do the same after PR 8.

## PR 1, app bugs

- [x] 1. On the Season tab, the numbers in "Your season" fly over the heading when the score card changes height. `rolls(with:)` in `Theme.swift` animates their position too. Only the digits should roll.
- [x] 2. In Create your player, the keyboard never closes. Close it on return, on scroll, and when any other control is tapped.
- [x] 3. Club initials flash before the badge loads. Keep loaded badges in memory and load the next opponent's early. Show initials only if there's no badge.

## PR 2, game bugs

- [x] 4. With a 2013 start, about 100 of the top 300 players lose 3 or more overall by mid-season in years 2 and 3. Check whether `applyHistoricSeason` adds real squads above the limit that `holdEliteTail` then enforces. Fewer than 5 should drop that much, as in a 2026 start.
- [x] 5. With a 2013 start, the inbox says a player has left, then the next real squad brings him back. Only announce moves that are still true once the new squads are in.
- [x] 6. A contract offer says "Rotation", but accepting it puts me in the youth team. The offer must show the role I'll really get.
- [x] 7. The website's "Chance to start" uses `selData().ps`, which leaves out the limits `playProbs()` puts on young players. Show the chance the game really uses for my next match.

## PR 3, Season tab and promotion (app)

- [x] 8. A player card at the top of the Season tab: overall in a ring like the one on the current Career tab, name, age, position, club, squad role, and how much my overall has changed this season. Make the ring its own shared view, because the Career redesign removes it there.
- [x] 9. On the last match card, list my goals and assists with the minute.
- [x] 10. Replace the full-screen "Block complete" sheet with a small "Training check-in" card on the Season tab, with a Change button. If I ignore it, keep my current focus and let me play on.
- [x] 11. The first time I move from the U18s to the first team, open a full screen: club badge, "You're in the first team", my age, new role, who is ahead of me, my first match, my U18 totals, a "Let's go" button and a success haptic. Send an inbox message too. If I'm later sent back to the U18s, use a normal card.

## PR 4, a real U18 team (game and app)

- [x] 12. Use the clubs and fixtures from `u18Table` for my own U18 matches, so I play top-flight academies home and away and the table uses my real results. Before: every U18 match is at home against random clubs. Fit the season to the size of each country's league.
- [x] 13. If I'm not picked for a U18 match, show the result with "You were not in the squad". Before: it's skipped.
- [x] 14. Give my club a lasting U18 squad: about 20 players with fixed names, positions, ages and ratings, who build up apps, goals, assists and ratings. Give the other U18 teams lasting names for their scorers.
- [x] 15. While I'm in the U18s, the Team tab shows the U18s: my spot, likely line-up, squad, stats and fixtures. Add a switch at the top to see the first team.
- [x] 16. Add the U18 league to the league menu, with its table, matches and leaders. Open it by default while I'm in the U18s.

## PR 5, clubs from other countries

- [x] 17. Add the strongest clubs from the other leagues in that folder, with their real squads and managers for each season from 2013/14, rated on the same scale as everyone else. Add enough to fill all three European competitions, up to 108 places. They only play in Europe: no league of their own, and they can't make me offers for now. After the last real season, keep them going like other clubs.
- [x] 18. Give each country the number of places it really had in each season. Places that belonged to countries we don't have go to the best remaining clubs from the added leagues.
- [x] 19. Use badges where we have them, initials where we don't. Tell Nitish how much bigger the app and save files get.

## PR 6, real Champions League and Europa League formats

- [x] 20. Champions League, up to 2023/24: 32 teams, 8 groups of 4, 6 games. The top two reach the last 16, where winners play runners-up. Third place drops into the Europa League.
- [x] 21. Europa League, up to 2020/21: 48 teams, 12 groups of 4, 6 games. The top two join the 8 third-placed Champions League teams in a two-legged round of 32. The 12 group winners and 4 best third-placed teams are seeded, face the other 16, and play the second leg at home.
- [x] 22. Europa League, 2021/22 to 2023/24: 32 teams, 8 groups of 4. Group winners go to the last 16. Runners-up play the third-placed Champions League teams for the other 8 places.
- [x] 23. From 2024/25, both have 36 teams in one league phase with 8 games each, 4 home and 4 away. The top 8 reach the last 16, 9th to 24th have a play-off, and the rest are out.
- [x] 24. Clubs from the same country can't meet in the groups, the league phase, the round of 32 or the last 16. From 2024/25, they can meet in the knockouts. Clubs from the same group can't meet in the first knockout round.
- [x] 25. Show groups as small tables in the app and on the website, with who goes through marked.

## PR 7, Conference League

- [x] 26. It starts in 2021/22 and must not exist before then.
- [x] 27. 2021/22 to 2023/24: 32 teams, 8 groups of 4, 6 games. Group winners go to the last 16. Runners-up play the third-placed Europa League teams for the other 8 places.
- [x] 28. From 2024/25: 36 teams in one league phase with 6 games each. The top 8 reach the last 16, 9th to 24th have a play-off, and nobody drops down from another competition.
- [x] 29. The winner gets a Europa League place the next season. The country rules in item 24 apply here too.

## PR 8, all the domestic cups

- [x] 30. Before writing code, look up the real rules for every season from 2013/14 and put them in a table here with sources: who enters and in which round, one or two legs, replays, extra time, the year it started or ended, and which European place the winner gets. Don't go from memory. After the last known season, keep the latest rules.
- [x] 31. Add the League Cup, Community Shield, EFL Trophy, Supercopa de España, DFL-Supercup, Supercoppa Italiana, Trophée des Champions, Coupe de la Ligue (until 2019/20) and UEFA Super Cup.
- [x] 32. Bring the five cups we already have in line with that table, including two-legged rounds and FA Cup replays in the seasons that had them.
- [x] 33. For the EFL Trophy, include the under-21 teams of the clubs that really send them.

### The rules (item 30)

Read on 27 December 2026 from the English Wikipedia page of every season of every cup, 2013/14 to 2026/27, and the page of each cup ("2016–17 EFL Cup", "FA Cup" and so on). Extra time and penalties were also counted match by match in those pages, which is how the years they changed were checked. Seasons are named by the year they start in. After 2026 the last rules stay.

| Cup | Who enters, and when | Legs and replays | Level after 90 minutes | The winner gets |
|---|---|---|---|---|
| FA Cup | Round 1: League One and Two (with 32 non-league clubs, which the game does not have). Round 3: Premier League and Championship. 64 clubs in round 3. | One match. Replay at the other ground: up to the quarter-finals to 2015; up to round 5 in 2016 and 2017; up to round 4 in 2018 and 2019; none in 2020; rounds 1 and 2 in 2021; up to round 4 in 2022 and 2023; none from 2024. Semi-finals and final on neutral ground. | Replay where there is one, then extra time and penalties | Europa League |
| League Cup | Round 1: Football League. Round 2: Premier League clubs not in Europe, and as many of the best Championship clubs as it takes to get 32 into round 3. Round 3: clubs in Europe. With nine clubs in Europe, four League Two clubs play a preliminary round. | One match; semi-finals over two legs, but one match in 2020. | To 2017 extra time and penalties, and in the semi-finals away goals after extra time. From 2018 straight to penalties, except in the final | Europa League to the 2019 season, then the Conference League |
| EFL Trophy | League One and Two. To 2015: a knockout in a northern and a southern half, 16 clubs with a bye in round 1. From 2016: 16 regional groups of four, each with one under-21 team, which plays all its group games away; the top two go through. Rounds 2 and 3 regional, group winners drawn against runners-up in round 2. | One match; to 2015 the two area finals were over two legs. Final at Wembley. | Penalties; extra time only in the final. A drawn group game: a point each, and one more for winning the penalties | Nothing |
| Community Shield | League champions v FA Cup winners; if they are the same, the league runners-up. | One match, neutral, before the season | Penalties | |
| Copa del Rey | Reserve teams may not enter. To 2018: third tier in round 1, second division in round 2, La Liga in the round of 32, the clubs in Europe drawn against the lowest. From 2019: all in round 1 except the four Supercopa clubs, who enter in the round of 32. | To 2018 two legs from the round of 32 to the semi-finals. From 2019 one match, semi-finals over two legs. The lower division is at home (first leg over two). Neutral final. | Away goals over two legs to 2020; extra time and penalties | Europa League |
| Supercopa de España | To 2018: league champions v cup winners (the cup runners-up after a double). From the 2019 season: first and second of the league and both cup finalists, filled up from the league. | To 2017 two legs, first at the cup winners'. 2018 one neutral match. From 2019 semi-finals and final in January, neutral. | Extra time and penalties | |
| DFB-Pokal | 64 clubs in round 1: both Bundesligas, four from the 3. Liga and the regional cup winners. No reserve teams. Round 1: the 3. Liga, the regional clubs and the bottom four of the second division are drawn at home against the rest. | One match. 3. Liga clubs are at home to higher ones. Neutral final. | Extra time and penalties | Europa League |
| DFL-Supercup | Champions v cup winners; after a double, the league runners-up are at home. | One match before the season | Penalties | |
| Coppa Italia | To 2020: Serie B in round 2, Serie A's 9th to 20th in round 3, the top eight in the round of 16. From 2021: Serie B and Serie A's 9th to 20th in round 1 (32 clubs), the top eight in the round of 16. | One match, semi-finals over two legs. Final in Rome. | Extra time and penalties. From 2024 extra time only in the semi-finals and the final. Away goals to 2020 | Europa League |
| Supercoppa Italiana | Champions v cup winners (the cup runners-up after a double). 2023 to 2025: first and second of the league and both cup finalists. | One match; 2023 to 2025 semi-finals and final. August in 2013, 2015 and 2017, otherwise December or January. | Extra time and penalties; penalties only in 2023 to 2025 | |
| Coupe de France | Ligue 2 in round 7, Ligue 1 in the round of 64. | One match. The first club drawn is at home, unless the other plays two levels lower. Neutral final. | To 2019 extra time and penalties. From 2020 straight to penalties, except in the final | Europa League |
| Coupe de la Ligue | Last played in 2019. Ligue 2 and a few third-tier clubs in rounds 1 and 2; Ligue 1 clubs not in Europe in round 3; clubs in Europe in the round of 16. | One match. Neutral final. | To 2015 extra time and penalties. From 2016 straight to penalties, except in the final | Europa League |
| Trophée des Champions | Champions v cup winners; after a double, the league runners-up. | One neutral match before the season; in January from 2023 to 2025. | Penalties | |
| UEFA Super Cup | Champions League winners v Europa League winners. | One neutral match in August | To 2022 extra time and penalties, from 2023 straight to penalties | |

A European place that a cup winner has already earned in the league goes to the next club in the league.

Under-21 teams in the EFL Trophy, 16 a season (the clubs that said no are left out):

- 2016: Blackburn, Brighton, Chelsea, Derby, Everton, Leicester, Middlesbrough, Norwich, Reading, Southampton, Stoke, Sunderland, Swansea, West Brom, West Ham, Wolves.
- 2017: Brighton, Chelsea, Everton, Fulham, Leicester, Man City, Middlesbrough, Newcastle, Reading, Southampton, Stoke, Sunderland, Swansea, Tottenham, West Brom, West Ham.
- 2018: as 2017, with Arsenal and Wolves for Reading and Sunderland.
- 2019: Arsenal, Aston Villa, Brighton, Chelsea, Everton, Fulham, Leicester, Liverpool, Man City, Man Utd, Newcastle, Norwich, Southampton, Tottenham, West Ham, Wolves.
- 2020: as 2019, with Leeds and West Brom for Everton and Tottenham.
- 2021 and 2022: Arsenal, Aston Villa, Brighton, Chelsea, Crystal Palace, Everton, Leeds, Leicester, Liverpool, Man City, Man Utd, Newcastle, Southampton, Tottenham, West Ham, Wolves.
- 2023 and 2024: as 2022, with Fulham and Nottingham Forest for Leeds and Southampton.
- 2025: as 2024, with Leeds for Leicester.
- 2026: Arsenal, Aston Villa, Brentford, Brighton, Chelsea, Crystal Palace, Everton, Fulham, Ipswich, Leeds, Liverpool, Man City, Newcastle, Nottingham Forest, Sunderland, Tottenham.

A club that has dropped to League One or Two plays with its first team instead, and the best club above that is not on the list takes its under-21 place.

Where the game has to differ: it has no non-league, regional or amateur clubs, so clubs that would have met one get a bye; its divisions have the clubs of today, so Ligue 1 and the Championship always have today's size; and every cup match before the end of the league is in midweek, because the league plays every weekend.

## For PRs 7 and 8

- [x] 34. No club plays twice in the same midweek or weekend. Managers rest players in the smaller cups, so young and squad players get more minutes there.
- [x] 35. Add each competition everywhere the current cups appear: fixtures, League tab, match reports, career stats, records, inbox, news, awards and the trophy grid. Super cups count as trophies, but rank below the main cups.

## Final check

- [x] Test every competition in every era: team numbers, games per club, home and away split, legs, no banned ties, one winner, and that it only exists in the right years.
- [x] Simulate 20 careers from 2013 and show who won each competition, how many clubs each country had in Europe, how many games a top club plays in a season, and how many minutes a 17 to 19 year old gets.

### What the 20 careers showed (28 December 2026)

20 careers from 2013, 16 seasons each, so 320 seasons. The most frequent winners, and how many clubs won it at all:

| Competition | Winners |
|---|---|
| Champions League | Bayern 61, Real Madrid 48, Barcelona 46, Arsenal 44, PSG 26 (26 clubs) |
| Europa League | Como 19, Chelsea 14, Atlético 13, Leverkusen 13, Roma 13 (81 clubs) |
| Conference League | Nottingham Forest 8, Brentford 6, Roma 5, Chelsea 5 (83 clubs) |
| FA Cup / League Cup | Arsenal 58, Man City 51, Liverpool 37 (37) / Arsenal 77, Man City 60, Liverpool 29 (32) |
| EFL Trophy | Wycombe 16, Preston 13, Oxford 13, Leyton Orient 13 (69) |
| Copa del Rey / DFB-Pokal | Barcelona 120, Real Madrid 92 (35) / Bayern 144, Dortmund 42 (37) |
| Coppa Italia / Coupe de France | Inter 72, Como 62, Roma 40 (33) / PSG 99, Marseille 22 (43) |
| Coupe de la Ligue, to 2019 | PSG 42, Paris FC 15, Marseille 11 (25) |

Clubs a season in the Champions League / Europa League / Conference League:

| Seasons | England | Spain | Germany | Italy | France |
|---|---|---|---|---|---|
| 2013 to 2020 | 4.1 / 2.4 | 4.1 / 2.8 | 3.9 / 2.5 | 3.0 / 2.9 | 2.5 / 2.6 |
| 2021 to 2023 | 4.0 / 2.4 / 1.0 | 4.7 / 2.0 / 0.3 | 4.3 / 2.0 / 1.0 | 4.0 / 2.0 / 1.0 | 2.0 / 3.1 / 1.0 |
| from 2024 | 5.0 / 2.2 / 0.9 | 4.8 / 2.0 / 1.0 | 4.2 / 2.1 / 1.0 | 4.2 / 2.0 / 1.0 | 3.2 / 2.8 / 0.8 |

- A top-division club in Europe plays 51 games a season on average and 68 at most; one that is not plays 39, and 53 at most.
- Players of 17, 18 and 19 at top-division clubs get 405, 475 and 592 minutes on average. About half never play, and 12, 15 and 20% get 900 or more.
- It found one crash, now fixed: an outside club that won the Europa League and was not in the next season's data had no place to go in the UEFA Super Cup.

---

# Part 6: overnight plan (27 December 2026)

Nitish's words, in order, without waiting for him. Nothing is merged and the app on his iPhone is not touched.

- [ ] **Step 1, finish PR 7.** Let the full iPhone run finish. If something fails, fix it and re-run just those tests, or the full suite if the fix affects other screens. The game checks have passed on #31 at 2d3f3dd on another computer: don't repeat them unless `src/` or `data/` changes. Note the final commit in the PR.
- [x] **Step 2, PR 8, all the domestic cups.** On top of PR 7. Items 30 to 35 and the final check above.

**Step 3, match stats, retirement and offers.** A new PR on top of PR 8. Only show numbers the game really uses. Leave out anything the website makes up or adds randomness to, such as the match duel, progressive carries and final-third accuracy.

- [ ] Match report: a "Your match" card near the top with the stats that matter for his position. Attackers and midfielders: shots, shots on target, xG, xA, key passes, passes completed, dribbles. Defenders and defensive midfielders: tackles, interceptions, passes completed, dribbles. Goalkeepers: saves, goals conceded, passes completed. Leave it out if he didn't play.
- [ ] Retirement: a full page with his legacy tier and score, seasons, games, goals, assists, caps, peak overall and trophies, plus a "New career" button that asks to confirm. It must still be there after closing and reopening the app.
- [ ] Offers: under "More about this offer", add the change from the current wage, where he'd rank among the club's earners, the bids so far and roughly how much the club can spend.
- [ ] An "About the data" page with the same credits as the website, including the Wikipedia licence.

**Step 4, Team and League redesign.** A new PR on top of step 3, in the same style as the new Career tab: big number first, most things straight on the black, few cards.

- [ ] Team, Squad part: his chance to start the next match as a very large number, from `startChance()`, with the opponent beside it. Below, him against the player in his place: overall, average rating, goals and assists a game. For goalkeepers, clean sheets instead of goals and assists. Then the manager's trust, the likely line-up on a pitch, the board's target with how far off it they are, and one row that opens the full squad.
- [ ] League, Table part: his club's position as a very large number, with the gap to the top and to the next important place. Below, a line that places the clubs around it by points, then the table with each club's last five results, then the top scorers with his own total under them.
- [ ] Keep the U18 switch, the U18 league, the other parts of both tabs and the league menu. Handle being injured, suspended, first choice, without a club, retired, and the first day of a season. Never show or hint at hidden potential.

**Rules.** Lime only on things that are active or can be tapped. The existing save must still load. Everything works with VoiceOver and at the largest text size. One simulator at a time, shut down when not in use; if memory gets low, wait for it to clear. Run only affected tests while working. Open a draft PR against main after each step. Run all the game checks and the full iPhone suite once at the end, on the final version. If a step gets stuck, write down why and don't build the next ones on broken code.

**In the morning:** what's finished, which version passed every test, what failed, and screenshots of every new screen at normal and largest text size.

---

## Known gaps

- Real contract lengths and transfer habits are approximations, not fitted to data.
- The realism test covers the top five leagues. Lower divisions are not checked.
- La Liga champions can still go past 100 points in a rare season (highest seen: 106).
- The iPhone spec's Swift is unbuilt, so expect small API fixes in Task 2.
- Season time on a real iPhone 16: about 0.3 seconds, and 0.2 to save (`-demo -bench`, 25 December 2026). The limit was 5 seconds, so nothing needs to be simmed with scores only.
