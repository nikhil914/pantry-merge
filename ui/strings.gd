class_name Strings
extends RefCounted
## Every player-facing line of the screens, in one place.

const APP: String = "Pantry Merge"
const TAGLINE: String = "Merge ingredients into treats and fill the orders."
const PLAY_NEW: String = "Open the pantry"
const PLAY_CONTINUE: String = "Continue"
const HOME_STATS: String = "Level %d · %d coins"
const RECIPE_BOOK: String = "Recipe book"
const SETTINGS: String = "Settings"
const HELP: String = "How to play"
const BACK: String = "Back"
const PANTRY: String = "Pantry"
const CLOSE: String = "Close"

const LEVEL: String = "Level %d"
const XP: String = "%d of %d XP"
const COINS: String = "%d"
const COINS_NAME: String = "%d coins"
const ENERGY: String = "%d/%d"
const ENERGY_NAME: String = "Energy %d of %d"
const ENERGY_NEXT: String = "next in %d:%02d"

const ITEM_LINE: String = "%s · %s %d of %d"
const ITEM_NEXT: String = "Makes %s"
const ITEM_TOP: String = "Top of the %s family"
const CRATE_LINE: String = "Crate · 1 energy per ingredient"
const CELL_EMPTY: String = "Empty"
const CELL_POS: String = "%s, row %d column %d"
const HOLDING: String = "Holding %s. Pick a cell."
const BOARD_NAME: String = "Pantry board"

const MOVED: String = "Moved %s."
const MERGED: String = "Merged into %s."
const SPAWNED: String = "New %s."
const SERVED: String = "Served for %d coins."
const SERVED_FRESH: String = "Served fresh for %d coins."
const SERVED_STAMP: String = "Served"
const BOARD_FULL: String = "Board full. Merge or serve to make room."

const ORDER_NAME: String = "Order %d: %s, %d coins"
const ORDER_READY: String = "ready to serve"
const ORDER_NEEDS: String = "Needs %s"
const ORDER_NEEDS_MERGE: String = "Needs %s: merge two %s."
const ORDER_NEEDS_CRATE: String = "Needs %s: tap the crate."
const SERVE: String = "Serve"
const FRESH: String = "+%d%%"

const OUT_TITLE: String = "Out of energy"
const OUT_BODY: String = "The crate refills by itself, one every %d seconds. Next one in %d:%02d."
const OUT_FULL: String = "Energy is full."
const REFILL: String = "Refill for %d coins"
const REFILL_SHORT: String = "Need %d coins to refill"
const KEEP: String = "Keep cooking"

const LEVEL_UP: String = "Level %d"
const LEVEL_UP_BODY: String = "Orders now ask for finer dishes and pay more."
const NEW_FAMILY: String = "New ingredients: %s"

const TIP_CRATE: String = "Tap the crate for an ingredient."
const TIP_MERGE: String = "Drag two matching items together."
const TIP_SERVE: String = "Tap a ready order to serve it."

const HELP_CARDS: Array[Array] = [
	["Tap the crate", "Each tap costs 1 energy and adds a basic ingredient. Energy refills by itself, also while the game is closed."],
	["Merge matching items", "Drag an item onto an identical one to make the next item up its family. Or tap one, then tap the other."],
	["Serve orders", "When a ticket turns green, tap it. Orders served while the ring is still full pay 50% more."],
]
const HELP_KEYS: String = "Keyboard: arrows move, Enter picks and places, 1 to 3 serve, H help, Esc back."
const HELP_ACCESS: String = "Every item shows its family shape and step number, so colour is never needed. Reduce motion, text size and a light or dark theme are in Settings."

const SET_SOUND: String = "Sound"
const SET_HAPTICS: String = "Vibration"
const SET_THEME: String = "Theme"
const SET_TEXT: String = "Text size"
const SET_MOTION: String = "Reduce motion"
const SET_TIPS: String = "First-run tips"
const SET_TIPS_AGAIN: String = "Show again"
const SET_TIPS_DONE: String = "Tips will show again"
const SET_CREDITS: String = "Credits"
const SET_PRIVACY: String = "Privacy policy"
const SET_PRIVACY_OPEN: String = "Open"
const PRIVACY_URL: String = "https://nikhil914.github.io/pantry-merge/privacy/"
const SET_GRAPHICS: String = "Graphics"
const SET_SHAKE: String = "Screen shake"
const SHAKES: Array[String] = ["Off", "Low", "Full"]
const GRAPHICS: Array[String] = ["Auto", "High", "Balanced", "Saver", "Simple board"]
const ON: String = "On"
const OFF: String = "Off"
const THEMES: Array[String] = ["System", "Light", "Dark"]
const TEXT_SIZES: Array[String] = ["Default", "Large", "Largest"]
const CREDITS_BODY: String = "Fredoka font by the Fredoka Project Authors, SIL Open Font License 1.1.\nSounds are synthesised in the game.\nArt is drawn in code.\nMade with Godot Engine."
const LICENCE_ENGINE: String = "This game uses Godot Engine, available under the following license:"

const BOOK_FOUND: String = "%d of %d found"
const BOOK_LOCKED: String = "Opens at level %d"
const BOOK_UNKNOWN: String = "Not made yet"
const RECIPES_AND_LOOKS: String = "Recipe book and looks"
const TROPHIES: String = "Achievements and stats"
const RECIPES_SHORT: String = "Recipes and looks"
const TROPHIES_SHORT: String = "Achievements"
const TODAY: String = "Today"
const SPECIALS: String = "Today's specials"
const SPECIALS_DONE_LINE: String = "All three done today."
const SPECIALS_PROGRESS: String = "%d of 3 done"
const SWAP: String = "Swap"
const SWAP_NAME: String = "Swap this special for another, once a day"
const GOAL_SERVE: String = "Serve %d orders"
const GOAL_FRESH: String = "Serve %d fresh orders"
const GOAL_MERGE: String = "Merge %d times"
const GOAL_MAKE: String = "Make a %s"
const GOAL_TWO: String = "Serve %d two-item orders"
const GOAL_TWO_ONE: String = "Serve a two-item order"
const GOAL_COINS: String = "Earn %d coins from orders"
const GOAL_COUNT: String = "%d/%d"
const GOAL_DONE: String = "Special done: %s"
const GOALS_LEFT: String = "%d of 3 specials done today"
const STREAK_LINE: String = "Streak %d · best %d · %d days played"
const STREAK_START: String = "Finish all three to start a streak."
const FREEZES: String = "Streak freezes: %d of 2"
const FREEZE_USED: String = "Your streak was kept with a freeze."
const FREEZES_USED: String = "Your streak was kept with %d freezes."
const WELCOME_BACK: String = "Welcome back! Today's specials are ready."
const NEXT_LOOK: String = "Next look: %s"
const NEXT_LOOK_PROGRESS: String = "%s · %d of %d"
const ALL_LOOKS: String = "Every look is open. Wear any you like."
const DAY_SERVED: String = "Orders today: %d · best day: %d"
const DAY_FASTEST: String = "Fastest fresh order: %s"
const NONE_YET: String = "none yet"
const NEW_BEST_DAY: String = "New best: %d orders in a day."
const NEW_FASTEST: String = "New best: fresh order in %s."
const NEW_LOOK: String = "New look unlocked: %s"
const NEW_ACHIEVEMENT: String = "Achievement: %s"
const HOME: String = "Home"
const FIRST_TITLE: String = "First order served!"
const FIRST_BODY: String = "Today's specials are open: three small goals for today. Finish all three to start a streak. New looks for your pantry unlock as you play."
const DONE_TITLE: String = "Today's specials are done"
const DONE_BODY: String = "That is a full day in the pantry. A good place to stop, or keep cooking."
const LOOKS: String = "Pantry looks"
const LOOKS_BODY: String = "Looks change how the pantry looks, never how it plays."
const LOOK_SLOTS: Dictionary = {"shelf": "Shelf", "wall": "Wallpaper", "crate": "Crate", "plates": "Plates on the recipe shelf"}
const LOOK_NAMES: Dictionary = {
	"oak": "Honey oak shelf", "walnut": "Walnut shelf", "mint": "Mint painted shelf",
	"cream": "Cream stripe wallpaper", "sage": "Sage check wallpaper", "night": "Night blue wallpaper",
	"pine": "Pine crate", "red": "Red painted crate", "basket": "Wicker basket crate",
	"plain": "Plain plates", "blue": "Blue rim plates", "gold": "Gold rim plates",
}
const LOOK_WEARING: String = "Wearing"
const LOOK_WEAR: String = "Wear"
const LOOK_NEED: Dictionary = {
	"found": "Discover %d items", "level": "Reach level %d", "specials": "Finish Today's specials on %d days",
	"achievements": "Earn %d achievements",
}
const LOOK_PROGRESS: String = "%d of %d"
const ACHIEVEMENTS: String = "Achievements"
const ACHIEVEMENTS_COUNT: String = "%d of %d earned"
const ACH_NAMES: Dictionary = {
	"merge_1": "Kitchen helper", "merge_2": "Busy hands", "merge_3": "Master mixer",
	"serve_1": "First tickets", "serve_2": "Regulars", "serve_3": "Neighbourhood favourite",
	"fresh_1": "Fresh off the shelf", "fresh_2": "Quick service", "fresh_3": "Lightning kitchen",
	"found_1": "Curious cook", "found_2": "Recipe hunter", "found_3": "Full pantry",
	"level_1": "Growing pantry", "level_2": "Head chef", "top_1": "Top of the family",
}
const ACH_NEED: Dictionary = {
	"merges": "Merge %d times", "served": "Serve %d orders", "fresh": "Serve %d fresh orders",
	"found": "Discover %d items", "level": "Reach level %d", "tops": "Make the last step of any family",
}
const STATS: String = "Stats"
const STAT_ROWS: Array[String] = [
	"Days played", "Streak", "Best streak", "Streak freezes", "Orders served", "Fresh orders",
	"Best day", "Fastest fresh order", "Merges", "Items discovered", "Favourite family",
]
const STATS_LOCAL: String = "Stats stay on this phone."
const SIMPLE_TITLE: String = "Try the simple board?"
const SIMPLE_BODY: String = "The 3D shelf is running slowly on this phone. The simple board plays the same and runs lighter. You can change it any time in Settings."
const SIMPLE_YES: String = "Use the simple board"
const SIMPLE_NO: String = "Keep the 3D shelf"
const PERF_LINE: String = "%d fps\n%d draw calls\n%d triangles"
const PERF_ON: String = "Performance overlay on"
const PERF_OFF: String = "Performance overlay off"
const QUIT: String = "Quit %s?"
const QUIT_STAY: String = "Keep playing"
const QUIT_GO: String = "Quit"
