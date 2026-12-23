# App content answers

For **App content** in Play Console. The basis column says what in the project each answer rests on.

| Form | Answer | Basis |
|---|---|---|
| Privacy policy | https://nikhil914.github.io/pantry-merge/privacy/ | Hosted in the public repository nikhil914.github.io, so it does not depend on this repository. Linked in Settings (`kit/shell.gd`) |
| Ads | No, my app does not contain ads | No ad SDK or plugin; the project's only addon is the test framework, which exports leave out |
| App access (sign-in details) | All functionality is available without restrictions | No accounts or logins. Families, looks and Today's specials open by playing |
| Content rating | See below | |
| Target audience | 13-15, 16-17 and 18 and over | See below |
| Data safety | No user data collected or shared | See below |
| Advertising ID | No | No `AD_ID` permission in the manifest and no SDK that could add it |
| Government app | No | A game by an independent developer |
| Financial features | My app doesn't provide any financial features | Coins are game points, earned in play and spent on energy (`rules/merge_game.gd`). They cannot be bought or cashed out |
| Health | My app doesn't have any health features | None in the game, no health permissions |
| News | No | A game |

The [financial](https://support.google.com/googleplay/android-developer/answer/13849271?hl=en) and [health](https://support.google.com/googleplay/android-developer/answer/14738291) forms are required even when the answer is none, from the closed test on. The [news](https://support.google.com/googleplay/android-developer/answer/10523915?hl=en) form is only for news and magazine apps. Play Console may word or order the forms differently.

## Content rating

Category: Game. The form asks for an email address, which is passed to the rating authorities. ([Content ratings](https://support.google.com/googleplay/android-developer/answer/9859655?hl=en))

| Topic | Answer | Basis |
|---|---|---|
| Violence, blood, fear | No | The screen shows food, a shelf and order tickets. No characters |
| Sexual content, nudity | No | None |
| Bad language | No | All texts are in `ui/strings.gd` and `data/balance.tres` |
| Drugs, alcohol, tobacco | No | The Bean family is coffee beans, ground coffee, a cup and a pot. If a question names caffeine, answer yes |
| Gambling, simulated gambling, paid random items | No | The crate gives a random ingredient for energy. Nothing is staked, and nothing can be bought |
| Digital purchases | No | No billing code or permission |
| Users interact or share content | No | Single player, no internet permission |
| Shares location | No | No location permission |

## Target audience

Choose **13-15, 16-17 and 18 and over**. Leave every group under 13 unticked.

- The game is not designed for children: play rests on reading order tickets, planning a board and managing energy, and the listing speaks to general puzzle players.
- Ticking any group under 13 brings in the [Families policy](https://support.google.com/googleplay/android-developer/answer/9867159?hl=en).
- The risk: Google can reject a 13+ app when its store listing looks made for children. Bright colours, rounded food and unlockable looks lean that way. What helps is that the icon, graphics and screenshots show food and no characters, mascots or children, and that the texts never mention kids or family. Keep it that way in later graphics.
- If Play asks whether the listing could unintentionally appeal to children, answer no. If a review disagrees, change the graphics first; adding younger age groups brings in the whole Families policy.

## Data safety

- Does your app collect or share any of the required user data types? **No**. The form then skips the questions about encryption and deletion.
- Basis: the manifest asks only for `android.permission.VIBRATE`. There is no internet permission and no network code. Progress and settings are saved in the app's own storage (`kit/save.gd`), and Android backup is off (`user_data_backup/allow=false`). The Settings link hands the privacy address to the phone's browser and sends nothing else.
- Data that stays on the device does not count as collected, but the form and a privacy policy are still required. ([Data safety](https://support.google.com/googleplay/android-developer/answer/10787469))
