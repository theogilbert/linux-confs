-- The `:name:` markdown draws as a picture.
--
-- GitHub and GitLab both render gemoji shortcodes wherever they render
-- markdown, so a file arrives with `:tada:` in the middle of a sentence
-- and the page it is read on shows 🎉. Read as it was written, that
-- sentence has a word missing and a colon on each side of it.
--
-- Drawn only: the file says `:tada:` and goes on saying it. Code is the
-- exception -- code that says `:tada:` says `:tada:` -- which is the
-- caller's to know, since this is handed prose and nothing else.
--
-- The list is short on purpose: the whole gemoji set is eighteen
-- hundred names and most of them are never typed. A name that is not
-- here is left exactly as it was written, which is what a page does
-- with one it does not know either.
--
-- None of them carry U+FE0F, the variation selector that asks for the
-- coloured picture rather than the black-and-white glyph -- `❤️` is
-- written here as `❤` -- and none is drawn with it either. Neovim
-- (0.11 on) and tmux count `⚠` and U+FE0F as two columns, but not
-- every terminal does: one that draws the pair in one cell puts what
-- follows a column short of where the others think it is, and the
-- rest of the line is drawn over the wrong cells. So the glyph is drawn
-- bare with a space after it, as wide as the pair, which every terminal
-- agrees on: one with a colour emoji font draws the picture over the
-- space, one without draws the glyph and the space. The same goes for a
-- pair the file has itself (`spaced`).

local M = {}

-- name -> the character it names.
M.by_name = {
  ["+1"] = "👍",
  ["-1"] = "👎",
  ["100"] = "💯",
  thumbsup = "👍",
  thumbsdown = "👎",
  ok_hand = "👌",
  clap = "👏",
  wave = "👋",
  raised_hands = "🙌",
  pray = "🙏",
  handshake = "🤝",
  muscle = "💪",
  point_up = "☝",
  point_down = "👇",
  point_left = "👈",
  point_right = "👉",
  v = "✌",
  crossed_fingers = "🤞",
  facepalm = "🤦",
  shrug = "🤷",
  bow = "🙇",
  eyes = "👀",
  brain = "🧠",

  grinning = "😀",
  smiley = "😃",
  smile = "😄",
  grin = "😁",
  laughing = "😆",
  sweat_smile = "😅",
  joy = "😂",
  rofl = "🤣",
  slightly_smiling_face = "🙂",
  upside_down_face = "🙃",
  wink = "😉",
  blush = "😊",
  innocent = "😇",
  heart_eyes = "😍",
  yum = "😋",
  stuck_out_tongue = "😛",
  stuck_out_tongue_winking_eye = "😜",
  hugs = "🤗",
  thinking = "🤔",
  zipper_mouth_face = "🤐",
  neutral_face = "😐",
  expressionless = "😑",
  no_mouth = "😶",
  smirk = "😏",
  unamused = "😒",
  roll_eyes = "🙄",
  grimacing = "😬",
  relieved = "😌",
  pensive = "😔",
  sleeping = "😴",
  mask = "😷",
  nauseated_face = "🤢",
  dizzy_face = "😵",
  exploding_head = "🤯",
  partying_face = "🥳",
  sunglasses = "😎",
  nerd_face = "🤓",
  confused = "😕",
  worried = "😟",
  slightly_frowning_face = "🙁",
  open_mouth = "😮",
  hushed = "😯",
  astonished = "😲",
  flushed = "😳",
  pleading_face = "🥺",
  fearful = "😨",
  cold_sweat = "😰",
  cry = "😢",
  sob = "😭",
  scream = "😱",
  confounded = "😖",
  persevere = "😣",
  disappointed = "😞",
  sweat = "😓",
  weary = "😩",
  tired_face = "😫",
  yawning_face = "🥱",
  triumph = "😤",
  rage = "😡",
  angry = "😠",
  smiling_imp = "😈",
  skull = "💀",
  poop = "💩",
  clown_face = "🤡",
  ghost = "👻",
  alien = "👽",
  robot = "🤖",

  heart = "❤",
  broken_heart = "💔",
  two_hearts = "💕",
  sparkling_heart = "💖",
  blue_heart = "💙",
  green_heart = "💚",
  yellow_heart = "💛",
  purple_heart = "💜",
  orange_heart = "🧡",
  black_heart = "🖤",
  white_heart = "🤍",

  rocket = "🚀",
  tada = "🎉",
  confetti_ball = "🎊",
  fire = "🔥",
  boom = "💥",
  sparkles = "✨",
  star = "⭐",
  star2 = "🌟",
  zap = "⚡",
  bulb = "💡",
  wrench = "🔧",
  hammer = "🔨",
  gear = "⚙",
  nut_and_bolt = "🔩",
  lock = "🔒",
  unlock = "🔓",
  key = "🔑",
  mag = "🔍",
  book = "📖",
  books = "📚",
  memo = "📝",
  pencil2 = "✏",
  clipboard = "📋",
  package = "📦",
  gift = "🎁",
  hourglass = "⏳",
  alarm_clock = "⏰",
  watch = "⌚",
  calendar = "📅",
  chart_with_upwards_trend = "📈",
  chart_with_downwards_trend = "📉",
  bar_chart = "📊",
  computer = "💻",
  floppy_disk = "💾",
  iphone = "📱",
  email = "📧",
  envelope = "✉",
  inbox_tray = "📥",
  outbox_tray = "📤",
  link = "🔗",
  paperclip = "📎",
  scissors = "✂",
  wastebasket = "🗑",
  microscope = "🔬",
  telescope = "🔭",
  balance_scale = "⚖",
  crystal_ball = "🔮",
  dart = "🎯",
  trophy = "🏆",
  medal_sports = "🏅",
  first_place_medal = "🥇",
  game_die = "🎲",
  video_game = "🎮",
  art = "🎨",
  musical_note = "🎵",
  headphones = "🎧",
  camera = "📷",
  movie_camera = "🎥",
  clapper = "🎬",
  tv = "📺",
  radio = "📻",

  bug = "🐛",
  ant = "🐜",
  snail = "🐌",
  turtle = "🐢",
  penguin = "🐧",
  whale = "🐳",
  dolphin = "🐬",
  cat = "🐱",
  dog = "🐶",
  octopus = "🐙",
  honeybee = "🐝",
  snake = "🐍",
  dragon = "🐉",
  unicorn = "🦄",

  white_check_mark = "✅",
  heavy_check_mark = "✔",
  x = "❌",
  warning = "⚠",
  no_entry = "⛔",
  no_entry_sign = "🚫",
  question = "❓",
  grey_question = "❔",
  exclamation = "❗",
  bangbang = "‼",
  information_source = "ℹ",
  recycle = "♻",
  construction = "🚧",
  stop_sign = "🛑",
  checkered_flag = "🏁",
  triangular_flag_on_post = "🚩",
  pushpin = "📌",
  round_pushpin = "📍",
  bookmark = "🔖",
  label = "🏷",
  new = "🆕",
  ok = "🆗",
  arrow_up = "⬆",
  arrow_down = "⬇",
  arrow_left = "⬅",
  arrow_right = "➡",
  arrows_counterclockwise = "🔄",
  ["repeat"] = "🔁",

  coffee = "☕",
  tea = "🍵",
  beer = "🍺",
  beers = "🍻",
  champagne = "🍾",
  cake = "🎂",
  pizza = "🍕",
  hamburger = "🍔",
  taco = "🌮",
  apple = "🍎",
  banana = "🍌",
  cherries = "🍒",
  watermelon = "🍉",
  popcorn = "🍿",
  cookie = "🍪",
  chocolate_bar = "🍫",
  doughnut = "🍩",
  ice_cream = "🍨",

  sunny = "☀",
  cloud = "☁",
  rainbow = "🌈",
  snowflake = "❄",
  snowman = "⛄",
  ocean = "🌊",
  earth_africa = "🌍",
  crescent_moon = "🌙",
  seedling = "🌱",
  herb = "🌿",
  four_leaf_clover = "🍀",
  maple_leaf = "🍁",
  cactus = "🌵",
  palm_tree = "🌴",
  evergreen_tree = "🌲",
  sunflower = "🌻",
  rose = "🌹",
  tulip = "🌷",
  cherry_blossom = "🌸",

  car = "🚗",
  bus = "🚌",
  train = "🚆",
  airplane = "✈",
  ship = "🚢",
  bike = "🚲",
  ambulance = "🚑",
  fire_engine = "🚒",
  helicopter = "🚁",
  anchor = "⚓",
  sailboat = "⛵",
  house = "🏠",
  office = "🏢",
  factory = "🏭",
  bank = "🏦",
  hospital = "🏥",
  school = "🏫",
}

local FE0F = "\239\184\143"
-- What may follow U+FE0F and make one character with what is before
-- it: a keycap (`1️⃣`) and a joiner (`❤️‍🔥`), which a space between would
-- break in two.
local JOINED = { ["\226\131\163"] = true, ["\226\128\141"] = true }

--- `text` with each glyph that has U+FE0F after it drawn bare, and as
--- many spaces after it as the pair is wider than the glyph alone.
function M.spaced(text)
  if not text:find(FE0F, 1, true) then
    return text
  end
  local out, at = {}, 1
  while true do
    local from, to = text:find(FE0F, at, true)
    if not from then
      break
    end
    local next3 = text:sub(to + 1, to + 3)
    local start = from - 1
    while start > at and text:byte(start) >= 0x80 and text:byte(start) < 0xC0 do
      start = start - 1
    end
    table.insert(out, text:sub(at, from - 1))
    if not JOINED[next3] and start >= at then
      local char = text:sub(start, from - 1)
      local extra = vim.api.nvim_strwidth(char .. FE0F) - vim.api.nvim_strwidth(char)
      table.insert(out, (" "):rep(math.max(extra, 0)))
    else
      table.insert(out, FE0F)
    end
    at = to + 1
  end
  table.insert(out, text:sub(at))
  return table.concat(out)
end

--- `char` drawn as the picture, taking the columns it takes as one.
function M.picture(char)
  return M.spaced(char .. FE0F)
end
local picture = M.picture

--- `text` with every `:name:` this knows drawn as the character it
--- names, and every one it does not left exactly as it was written.
function M.render(text)
  if type(text) ~= "string" or not text:find(":", 1, true) then
    return text
  end
  return (
    text:gsub(":([%w_+%-]+):", function(name)
      local char = M.by_name[name]
      return char and picture(char)
    end)
  )
end

return M
