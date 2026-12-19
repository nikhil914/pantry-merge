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
const SET_GRAPHICS: String = "Graphics"
const SET_SHAKE: String = "Screen shake"
const SHAKES: Array[String] = ["Off", "Low", "Full"]
const GRAPHICS: Array[String] = ["Auto", "High", "Balanced", "Saver", "Simple board"]
const ON: String = "On"
const OFF: String = "Off"
const THEMES: Array[String] = ["System", "Light", "Dark"]
const TEXT_SIZES: Array[String] = ["Default", "Large", "Largest"]
const CREDITS_BODY: String = "Fredoka font by the Fredoka Project Authors, SIL Open Font License 1.1.\nSounds are synthesised in the game.\nArt is drawn in code."

const BOOK_FOUND: String = "%d of %d found"
const BOOK_LOCKED: String = "Opens at level %d"
const BOOK_UNKNOWN: String = "Not made yet"
const QUIT: String = "Quit %s?"
const QUIT_STAY: String = "Keep playing"
const QUIT_GO: String = "Quit"
