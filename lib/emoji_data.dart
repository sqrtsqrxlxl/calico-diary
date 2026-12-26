/// The emoji to choose from, in Unicode's own order: each one, then the words
/// it is found by. Kept to those that Android and Windows of the last few years
/// can draw. Country flags are left out, as Windows shows only their letters.
const emojiGroups = {
  'Smileys': '''
😀 grinning face happy smile
😃 smiling face open mouth happy
😄 smiling face open mouth and smiling eyes happy
😁 grinning face smiling eyes
😆 smiling face open mouth and tightly closed eyes
😅 smiling face open mouth and cold sweat
🤣 rolling on the floor laughing laugh lol
😂 face tears of joy laugh lol
🙂 slightly smiling face
🙃 upside down face
🫠 melting face
😉 winking face
😊 smiling face smiling eyes
😇 smiling face halo
🥰 smiling face smiling eyes and three hearts love
😍 smiling face heart shaped eyes love
🤩 grinning face star eyes
😘 face throwing a kiss
😗 kissing face
☺️ white smiling face
😚 kissing face closed eyes
😙 kissing face smiling eyes
🥲 smiling face tear sad happy
😋 face savouring delicious food
😛 face stuck out tongue
😜 face stuck out tongue and winking eye
🤪 grinning face one large and one small eye
😝 face stuck out tongue and tightly closed eyes
🤑 money mouth face
🤗 hugging face
🤭 smiling face smiling eyes and hand covering mouth
🫢 face open eyes and hand over mouth
🫣 face peeking eye
🤫 face finger covering closed lips
🤔 thinking face
🫡 saluting face
🤐 zipper mouth face
🤨 face one eyebrow raised
😐 neutral face
😑 expressionless face
😶 face without mouth
🫥 dotted line face
😶‍🌫️ face in clouds
😏 smirking face
😒 unamused face
🙄 face rolling eyes
😬 grimacing face
😮‍💨 face exhaling sigh
🤥 lying face
😌 relieved face
😔 pensive face
😪 sleepy face
🤤 drooling face
😴 sleeping face sleep tired
😷 face medical mask sick ill
🤒 face thermometer sick ill
🤕 face head bandage
🤢 nauseated face
🤮 face open mouth vomiting
🤧 sneezing face
🥵 overheated face
🥶 freezing face
🥴 face uneven eyes and wavy mouth
😵 dizzy face
😵‍💫 dizzy face
🤯 shocked face exploding head
🤠 face cowboy hat
🥳 face party horn and party hat
🥸 disguised face
😎 smiling face sunglasses
🤓 nerd face
🧐 face monocle
😕 confused face
🫤 face diagonal mouth
😟 worried face
🙁 slightly frowning face
☹️ white frowning face
😮 face open mouth
😯 hushed face
😲 astonished face
😳 flushed face
🥺 face pleading eyes
🥹 face holding back tears
😦 frowning face open mouth
😧 anguished face
😨 fearful face
😰 face open mouth and cold sweat
😥 disappointed but relieved face
😢 crying face sad
😭 loudly crying face sad cry
😱 face screaming in fear
😖 confounded face
😣 persevering face
😞 disappointed face
😓 face cold sweat
😩 weary face
😫 tired face
🥱 yawning face
😤 face look of triumph
😡 pouting face angry
😠 angry face
🤬 serious face symbols covering mouth
😈 smiling face horns
👿 imp
💀 skull
☠️ skull and crossbones
💩 pile of poo
🤡 clown face
👹 japanese ogre
👺 japanese goblin
👻 ghost
👽 extraterrestrial alien
👾 alien monster
🤖 robot face
😺 smiling cat face open mouth
😸 grinning cat face smiling eyes
😹 cat face tears of joy
😻 smiling cat face heart shaped eyes
😼 cat face wry smile
😽 kissing cat face closed eyes
🙀 weary cat face
😿 crying cat face
😾 pouting cat face
🙈 see no evil monkey
🙉 hear no evil monkey
🙊 speak no evil monkey
💌 love letter
💘 heart arrow
💝 heart ribbon
💖 sparkling heart
💗 growing heart
💓 beating heart
💞 revolving hearts
💕 two hearts
💟 heart decoration
❣️ heavy heart exclamation mark ornament
💔 broken heart
❤️‍🔥 heart on fire
❤️‍🩹 mending heart
❤️ heavy black heart love red
🧡 orange heart
💛 yellow heart
💚 green heart
💙 blue heart
💜 purple heart
🤎 brown heart
🖤 black heart
🤍 white heart
💋 kiss mark
💯 hundred points symbol
💢 anger symbol
💥 collision symbol
💫 dizzy symbol
💦 splashing sweat symbol
💨 dash symbol
🕳️ hole
💬 speech balloon
👁️‍🗨️ eye in speech bubble
🗨️ left speech bubble
🗯️ right anger bubble
💭 thought balloon
💤 sleeping symbol
''',
  'People': '''
👋 waving hand sign
🤚 raised back of hand
🖐️ raised hand fingers splayed
✋ raised hand
🖖 raised hand part between middle and ring fingers
🫱 rightwards hand
🫲 leftwards hand
🫳 palm down hand
🫴 palm up hand
👌 ok hand sign
🤌 pinched fingers
🤏 pinching hand
✌️ victory hand
🤞 hand index and middle fingers crossed
🫰 hand index finger and thumb crossed
🤟 i love you hand sign
🤘 sign of the horns
🤙 call me hand
👈 white left pointing backhand index
👉 white right pointing backhand index
👆 white up pointing backhand index
👇 white down pointing backhand index
☝️ white up pointing index
🫵 index pointing at the viewer
👍 thumbs up sign
👎 thumbs down sign
✊ raised fist
👊 fisted hand sign
🤛 left facing fist
🤜 right facing fist
👏 clapping hands sign
🙌 person raising both hands in celebration
🫶 heart hands
👐 open hands sign
🤲 palms up together
🤝 handshake
🙏 person folded hands
✍️ writing hand
💅 nail polish
🤳 selfie
💪 flexed biceps gym strong workout
🦾 mechanical arm
🦿 mechanical leg
🦵 leg
🦶 foot
👂 ear
🦻 ear hearing aid
👃 nose
🧠 brain
🫀 anatomical heart
🫁 lungs
🦷 tooth dentist teeth
🦴 bone
👀 eyes
👁️ eye
👅 tongue
👄 mouth
🫦 biting lip
👶 baby child
🧒 child
👦 boy
👧 girl
🧑 adult
👱 person blond hair
🧑‍🦰 person red hair
🧑‍🦱 person curly hair
🧑‍🦳 person white hair
🧑‍🦲 person bald
👨 man
🧔 bearded person
👩 woman
🧓 older adult
👴 older man
👵 older woman
🙍 person frowning
🙎 person pouting face
🙅 face no good gesture
🙆 face ok gesture
💁 information desk person
🙋 happy person raising one hand
🧏 deaf person
🙇 person bowing deeply
🤦 face palm
🤷 shrug
🧑‍⚕️ health worker doctor nurse
🧑‍🎓 student graduate
🧑‍🏫 teacher
🧑‍⚖️ judge
🧑‍🌾 farmer
🧑‍🍳 cook chef
🧑‍🔧 mechanic
🧑‍🏭 factory worker
🧑‍💼 office worker
🧑‍🔬 scientist lab
🧑‍💻 technologist coder computer
🧑‍🎤 singer
🧑‍🎨 artist
🧑‍✈️ pilot
🧑‍🚀 astronaut
🧑‍🚒 firefighter
👮 police officer
🕵️ sleuth or spy
💂 guardsman
🥷 ninja
👷 construction worker
🫅 person crown
🤴 prince
👸 princess
👳 man turban
👲 man gua pi mao
🧕 person headscarf
🤵 man in tuxedo
👰 bride veil
🤰 pregnant woman
🫃 pregnant man
🫄 pregnant person
🤱 breast feeding
👼 baby angel
🎅 father christmas xmas
🤶 mother christmas
🦸 superhero
🦹 supervillain
🧙 mage
🧚 fairy
🧛 vampire
🧜 merperson
🧝 elf
🧞 genie
🧟 zombie
🧌 troll
💆 face massage
💇 haircut hair barber
🚶 pedestrian walk
🧍 standing person
🧎 kneeling person
🏃 runner run running
💃 dancer
🕺 man dancing
🕴️ man in business suit levitating
👯 woman bunny ears
🧖 person in steamy room
🧗 person climbing
🤺 fencer
🏇 horse racing
⛷️ skier
🏂 snowboarder
🏌️ golfer
🏄 surfer
🚣 rowboat
🏊 swimmer swim
⛹️ person ball
🏋️ weight lifter gym weights
🚴 bicyclist bike cycle cycling
🚵 mountain bicyclist
🤸 person doing cartwheel
🤼 wrestlers
🤽 water polo
🤾 handball
🤹 juggling
🧘 person in lotus position yoga meditation
🛀 bath bath
🛌 sleeping accommodation
🧑‍🤝‍🧑 people holding hands friends
👭 two women holding hands
👫 man and woman holding hands
👬 two men holding hands
💏 kiss
💑 couple heart
🗣️ speaking head in silhouette
👤 bust in silhouette
👥 busts in silhouette
🫂 people hugging
👪 family
👣 footprints
''',
  'Animals and nature': '''
🐵 monkey face
🐒 monkey
🦍 gorilla
🦧 orangutan
🐶 dog face puppy pet
🐕 dog
🦮 guide dog
🐕‍🦺 service dog
🐩 poodle
🐺 wolf face
🦊 fox face
🦝 raccoon
🐱 cat face kitten pet
🐈 cat
🐈‍⬛ black cat
🦁 lion face
🐯 tiger face
🐅 tiger
🐆 leopard
🐴 horse face
🐎 horse
🦄 unicorn face
🦓 zebra face
🦌 deer
🦬 bison
🐮 cow face
🐂 ox
🐃 water buffalo
🐄 cow
🐷 pig face
🐖 pig
🐗 boar
🐽 pig nose
🐏 ram
🐑 sheep
🐐 goat
🐪 dromedary camel
🐫 bactrian camel
🦙 llama
🦒 giraffe face
🐘 elephant
🦣 mammoth
🦏 rhinoceros
🦛 hippopotamus
🐭 mouse face
🐁 mouse
🐀 rat
🐹 hamster face
🐰 rabbit face
🐇 rabbit
🐿️ chipmunk
🦫 beaver
🦔 hedgehog
🦇 bat
🐻 bear face
🐻‍❄️ polar bear
🐨 koala
🐼 panda face
🦥 sloth
🦦 otter
🦨 skunk
🦘 kangaroo
🦡 badger
🐾 paw prints
🦃 turkey
🐔 chicken
🐓 rooster
🐣 hatching chick
🐤 baby chick
🐥 front facing baby chick
🐦 bird
🐧 penguin
🕊️ dove of peace
🦅 eagle
🦆 duck
🦢 swan
🦉 owl
🦤 dodo
🪶 feather
🦩 flamingo
🦚 peacock
🦜 parrot
🐸 frog face
🐊 crocodile
🐢 turtle
🦎 lizard
🐍 snake
🐲 dragon face
🐉 dragon
🦕 sauropod
🦖 t rex
🐳 spouting whale
🐋 whale
🐬 dolphin
🦭 seal
🐟 fish
🐠 tropical fish
🐡 blowfish
🦈 shark
🐙 octopus
🐚 spiral shell
🪸 coral
🐌 snail
🦋 butterfly
🐛 bug
🐜 ant
🐝 honeybee
🪲 beetle
🐞 lady beetle
🦗 cricket
🪳 cockroach
🕷️ spider
🕸️ spider web
🦂 scorpion
🦟 mosquito
🪰 fly
🪱 worm
🦠 microbe
💐 bouquet
🌸 cherry blossom
💮 white flower
🪷 lotus
🏵️ rosette
🌹 rose
🥀 wilted flower
🌺 hibiscus
🌻 sunflower
🌼 blossom
🌷 tulip
🌱 seedling
🪴 potted plant water plant
🌲 evergreen tree
🌳 deciduous tree
🌴 palm tree
🌵 cactus
🌾 ear of rice
🌿 herb
☘️ shamrock
🍀 four leaf clover
🍁 maple leaf
🍂 fallen leaf
🍃 leaf fluttering in wind
🪹 empty nest
🪺 nest eggs
🍄 mushroom
''',
  'Food and drink': '''
🍇 grapes
🍈 melon
🍉 watermelon
🍊 tangerine
🍋 lemon
🍌 banana
🍍 pineapple
🥭 mango
🍎 red apple
🍏 green apple
🍐 pear
🍑 peach
🍒 cherries
🍓 strawberry
🫐 blueberries
🥝 kiwifruit
🍅 tomato
🫒 olive
🥥 coconut
🥑 avocado
🍆 aubergine
🥔 potato
🥕 carrot
🌽 ear of maize
🌶️ hot pepper
🫑 bell pepper
🥒 cucumber
🥬 leafy green
🥦 broccoli
🧄 garlic
🧅 onion
🥜 peanuts
🫘 beans
🌰 chestnut
🍞 bread
🥐 croissant
🥖 baguette bread
🫓 flatbread
🥨 pretzel
🥯 bagel
🥞 pancakes
🧇 waffle
🧀 cheese wedge
🍖 meat on bone
🍗 poultry leg
🥩 cut of meat
🥓 bacon
🍔 hamburger
🍟 french fries
🍕 slice of pizza
🌭 hot dog
🥪 sandwich
🌮 taco
🌯 burrito
🫔 tamale
🥙 stuffed flatbread
🧆 falafel
🥚 egg
🍳 cooking
🥘 shallow pan of food
🍲 pot of food
🫕 fondue
🥣 bowl spoon
🥗 green salad
🍿 popcorn
🧈 butter
🧂 salt shaker
🥫 canned food
🍱 bento box
🍘 rice cracker
🍙 rice ball
🍚 cooked rice
🍛 curry and rice
🍜 steaming bowl
🍝 spaghetti
🍠 roasted sweet potato
🍢 oden
🍣 sushi
🍤 fried shrimp
🍥 fish cake swirl design
🥮 moon cake
🍡 dango
🥟 dumpling
🥠 fortune cookie
🥡 takeout box
🦀 crab
🦞 lobster
🦐 shrimp
🦑 squid
🦪 oyster
🍦 soft ice cream
🍧 shaved ice
🍨 ice cream
🍩 doughnut
🍪 cookie
🎂 birthday cake cake
🍰 shortcake
🧁 cupcake
🥧 pie
🍫 chocolate bar
🍬 candy
🍭 lollipop
🍮 custard
🍯 honey pot
🍼 baby bottle
🥛 glass of milk
☕ hot beverage coffee tea
🫖 teapot
🍵 teacup without handle tea
🍶 sake bottle and cup
🍾 bottle popping cork
🍷 wine glass wine alcohol
🍸 cocktail glass
🍹 tropical drink
🍺 beer mug beer
🍻 clinking beer mugs
🥂 clinking glasses
🥃 tumbler glass
🫗 pouring liquid
🥤 cup straw
🧋 bubble tea
🧃 beverage box
🧉 mate drink
🧊 ice cube
🥢 chopsticks
🍽️ fork and knife plate dinner restaurant
🍴 fork and knife dinner
🥄 spoon
🔪 hocho
🫙 jar
🏺 amphora
''',
  'Places and weather': '''
🌍 earth globe europe africa
🌎 earth globe americas
🌏 earth globe asia australia
🌐 globe meridians
🗺️ world map
🗾 silhouette of japan
🧭 compass
🏔️ snow capped mountain
⛰️ mountain
🌋 volcano
🗻 mount fuji
🏕️ camping
🏖️ beach umbrella holiday sea
🏜️ desert
🏝️ desert island
🏞️ national park
🏟️ stadium
🏛️ classical building
🏗️ building construction
🧱 brick
🪨 rock
🪵 wood
🛖 hut
🏘️ house buildings
🏚️ derelict house building
🏠 house building home
🏡 house garden home
🏢 office building
🏣 japanese post office
🏤 european post office
🏥 hospital
🏦 bank
🏨 hotel
🏩 love hotel
🏪 convenience store
🏫 school
🏬 department store
🏭 factory
🏯 japanese castle
🏰 european castle
💒 wedding wedding
🗼 tokyo tower
🗽 statue of liberty
⛪ church
🕌 mosque
🛕 hindu temple
🕍 synagogue
⛩️ shinto shrine
🕋 kaaba
⛲ fountain
⛺ tent
🌁 foggy
🌃 night stars
🏙️ cityscape
🌄 sunrise over mountains
🌅 sunrise
🌆 cityscape at dusk
🌇 sunset over buildings
🌉 bridge at night
♨️ hot springs
🎠 carousel horse
🛝 playground slide
🎡 ferris wheel
🎢 roller coaster
💈 barber pole
🎪 circus tent
🚂 steam locomotive
🚃 railway car
🚄 high speed train
🚅 high speed train bullet nose
🚆 train
🚇 metro
🚈 light rail
🚉 station
🚊 tram
🚝 monorail
🚞 mountain railway
🚋 tram car
🚌 bus
🚍 oncoming bus
🚎 trolleybus
🚐 minibus
🚑 ambulance
🚒 fire engine
🚓 police car
🚔 oncoming police car
🚕 taxi
🚖 oncoming taxi
🚗 automobile car drive
🚘 oncoming automobile
🚙 recreational vehicle
🛻 pickup truck
🚚 delivery truck
🚛 articulated lorry
🚜 tractor
🏎️ racing car
🏍️ racing motorcycle
🛵 motor scooter
🦽 manual wheelchair
🦼 motorized wheelchair
🛺 auto rickshaw
🚲 bicycle bike
🛴 scooter
🛹 skateboard
🛼 roller skate
🚏 bus stop
🛣️ motorway
🛤️ railway track
🛢️ oil drum
⛽ fuel pump
🛞 wheel
🚨 police cars revolving light
🚥 horizontal traffic light
🚦 vertical traffic light
🛑 octagonal sign
🚧 construction sign
⚓ anchor
🛟 ring buoy
⛵ sailboat
🛶 canoe
🚤 speedboat
🛳️ passenger ship
⛴️ ferry
🛥️ motor boat
🚢 ship
✈️ airplane plane flight travel holiday
🛩️ small airplane
🛫 airplane departure
🛬 airplane arriving
🪂 parachute
💺 seat
🚁 helicopter
🚟 suspension railway
🚠 mountain cableway
🚡 aerial tramway
🛰️ satellite
🚀 rocket
🛸 flying saucer
🛎️ bellhop bell
🧳 luggage travel holiday suitcase
⌛ hourglass
⏳ hourglass flowing sand time wait countdown
⌚ watch
⏰ alarm clock time
⏱️ stopwatch
⏲️ timer clock
🕰️ mantelpiece clock
🕛 clock face twelve oclock
🕧 clock face twelve thirty
🕐 clock face one oclock
🕜 clock face one thirty
🕑 clock face two oclock
🕝 clock face two thirty
🕒 clock face three oclock
🕞 clock face three thirty
🕓 clock face four oclock
🕟 clock face four thirty
🕔 clock face five oclock
🕠 clock face five thirty
🕕 clock face six oclock
🕡 clock face six thirty
🕖 clock face seven oclock
🕢 clock face seven thirty
🕗 clock face eight oclock
🕣 clock face eight thirty
🕘 clock face nine oclock
🕤 clock face nine thirty
🕙 clock face ten oclock
🕥 clock face ten thirty
🕚 clock face eleven oclock
🕦 clock face eleven thirty
🌑 new moon symbol
🌒 waxing crescent moon symbol
🌓 first quarter moon symbol
🌔 waxing gibbous moon symbol
🌕 full moon symbol
🌖 waning gibbous moon symbol
🌗 last quarter moon symbol
🌘 waning crescent moon symbol
🌙 crescent moon
🌚 new moon face
🌛 first quarter moon face
🌜 last quarter moon face
🌡️ thermometer
☀️ black sun rays sunny
🌝 full moon face
🌞 sun face sunny
🪐 ringed planet
⭐ white medium star favourite
🌟 glowing star
🌠 shooting star
🌌 milky way
☁️ cloud
⛅ sun behind cloud
⛈️ thunder cloud and rain
🌤️ white sun small cloud
🌥️ white sun behind cloud
🌦️ white sun behind cloud rain
🌧️ cloud rain rain
🌨️ cloud snow
🌩️ cloud lightning
🌪️ cloud tornado
🌫️ fog
🌬️ wind blowing face
🌀 cyclone
🌈 rainbow
🌂 closed umbrella
☂️ umbrella
☔ umbrella rain drops
⛱️ umbrella on ground
⚡ high voltage sign
❄️ snowflake
☃️ snowman
⛄ snowman without snow
☄️ comet
🔥 fire streak hot
💧 droplet water plant
🌊 water wave
''',
  'Activities': '''
🎃 jack o lantern
🎄 christmas tree xmas
🎆 fireworks
🎇 firework sparkler
🧨 firecracker
✨ sparkles
🎈 balloon
🎉 party popper celebrate congratulations
🎊 confetti ball
🎋 tanabata tree
🎍 pine decoration
🎎 japanese dolls
🎏 carp streamer
🎐 wind chime
🎑 moon viewing ceremony
🧧 red gift envelope
🎀 ribbon
🎁 wrapped present
🎗️ reminder ribbon
🎟️ admission tickets concert
🎫 ticket concert
🎖️ military medal
🏆 trophy
🏅 sports medal
🥇 first place medal
🥈 second place medal
🥉 third place medal
⚽ soccer ball football
⚾ baseball
🥎 softball
🏀 basketball and hoop
🏐 volleyball
🏈 american football american
🏉 rugby football
🎾 tennis racquet and ball
🥏 flying disc
🎳 bowling
🏏 cricket bat and ball
🏑 field hockey stick and ball
🏒 ice hockey stick and puck
🥍 lacrosse stick and ball
🏓 table tennis paddle and ball
🏸 badminton racquet and shuttlecock
🥊 boxing glove
🥋 martial arts uniform
🥅 goal net
⛳ flag in hole
⛸️ ice skate
🎣 fishing pole and fish
🤿 diving mask
🎽 running shirt sash
🎿 ski and ski boot
🛷 sled
🥌 curling stone
🎯 direct hit
🪀 yo yo
🪁 kite
🔫 pistol
🎱 billiards
🔮 crystal ball
🪄 magic wand
🎮 video game game gaming
🕹️ joystick
🎰 slot machine
🎲 game die
🧩 jigsaw puzzle piece
🧸 teddy bear
🪅 pinata
🪩 mirror ball
🪆 nesting dolls
♠️ black spade suit
♥️ black heart suit
♦️ black diamond suit
♣️ black club suit
♟️ black chess pawn
🃏 playing card black joker
🀄 mahjong tile red dragon
🎴 flower playing cards
🎭 performing arts
🖼️ frame picture
🎨 artist palette
🧵 spool of thread
🪡 sewing needle
🧶 ball of yarn
🪢 knot
''',
  'Objects': '''
👓 eyeglasses
🕶️ dark sunglasses
🥽 goggles
🥼 lab coat
🦺 safety vest
👔 necktie
👕 t shirt
👖 jeans
🧣 scarf
🧤 gloves
🧥 coat
🧦 socks
👗 dress
👘 kimono
🥻 sari
🩱 one piece swimsuit
🩲 briefs
🩳 shorts
👙 bikini
👚 womans clothes
👛 purse
👜 handbag
👝 pouch
🛍️ shopping bags
🎒 school satchel
🩴 thong sandal
👞 mans shoe
👟 athletic shoe
🥾 hiking boot
🥿 flat shoe
👠 high heeled shoe
👡 womans sandal
🩰 ballet shoes
👢 womans boots
👑 crown
👒 womans hat
🎩 top hat
🎓 graduation cap graduation university
🧢 billed cap
🪖 military helmet
⛑️ helmet white cross
📿 prayer beads
💄 lipstick
💍 ring wedding engaged
💎 gem stone
🔇 speaker cancellation stroke
🔈 speaker
🔉 speaker one sound wave
🔊 speaker three sound waves
📢 public address loudspeaker
📣 cheering megaphone
📯 postal horn
🔔 bell
🔕 bell cancellation stroke
🎼 musical score
🎵 musical note music
🎶 multiple musical notes music
🎙️ studio microphone
🎚️ level slider
🎛️ control knobs
🎤 microphone sing concert karaoke
🎧 headphone
📻 radio
🎷 saxophone
🪗 accordion
🎸 guitar concert music
🎹 musical keyboard
🎺 trumpet
🎻 violin
🪕 banjo
🥁 drum drumsticks
🪘 long drum
📱 mobile phone
📲 mobile phone rightwards arrow at left
☎️ black telephone
📞 telephone receiver
📟 pager
📠 fax machine
🔋 battery
🪫 low battery
🔌 electric plug
💻 personal computer computer work
🖥️ desktop computer
🖨️ printer
⌨️ keyboard
🖱️ three button mouse
🖲️ trackball
💽 minidisc
💾 floppy disk
💿 optical disc
📀 dvd
🧮 abacus
🎥 movie camera film
🎞️ film frames
📽️ film projector
🎬 clapper board film movie
📺 television tv
📷 camera
📸 camera flash
📹 video camera
📼 videocassette
🔍 left pointing magnifying glass
🔎 right pointing magnifying glass
🕯️ candle
💡 electric light bulb
🔦 electric torch
🏮 izakaya lantern
🪔 diya lamp
📔 notebook decorative cover
📕 closed book
📖 open book read reading
📗 green book
📘 blue book
📙 orange book
📚 books study read reading library
📓 notebook
📒 ledger
📃 page curl
📜 scroll
📄 page facing up
📰 newspaper
🗞️ rolled up newspaper
📑 bookmark tabs
🔖 bookmark
🏷️ label
💰 money bag pay salary
🪙 coin
💴 banknote yen sign
💵 banknote dollar sign
💶 banknote euro sign
💷 banknote pound sign
💸 money wings
💳 credit card pay bank
🧾 receipt
💹 chart upwards trend and yen sign
✉️ envelope
📧 e mail symbol
📨 incoming envelope
📩 envelope downwards arrow above
📤 outbox tray
📥 inbox tray
📦 package
📫 closed mailbox raised flag
📪 closed mailbox lowered flag
📬 open mailbox raised flag
📭 open mailbox lowered flag
📮 postbox
🗳️ ballot box ballot
✏️ pencil
✒️ black nib
🖋️ lower left fountain pen
🖊️ lower left ballpoint pen
🖌️ lower left paintbrush
🖍️ lower left crayon
📝 memo exam write note
💼 briefcase work job
📁 file folder
📂 open file folder
🗂️ card index dividers
📅 calendar date
📆 tear off calendar
🗒️ spiral note pad
🗓️ spiral calendar pad date
📇 card index
📈 chart upwards trend
📉 chart downwards trend
📊 bar chart
📋 clipboard
📌 pushpin
📍 round pushpin
📎 paperclip
🖇️ linked paperclips
📏 straight ruler
📐 triangular ruler
✂️ black scissors
🗃️ card file box
🗄️ file cabinet
🗑️ wastebasket
🔒 lock
🔓 open lock
🔏 lock ink pen
🔐 closed lock key
🔑 key
🗝️ old key
🔨 hammer
🪓 axe
⛏️ pick
⚒️ hammer and pick
🛠️ hammer and wrench
🗡️ dagger knife
⚔️ crossed swords
💣 bomb
🪃 boomerang
🏹 bow and arrow
🛡️ shield
🪚 carpentry saw
🔧 wrench
🪛 screwdriver
🔩 nut and bolt
⚙️ gear
🗜️ compression
⚖️ scales
🦯 probing cane
🔗 link symbol
⛓️ chains
🪝 hook
🧰 toolbox
🧲 magnet
🪜 ladder
⚗️ alembic
🧪 test tube
🧫 petri dish
🧬 dna double helix
🔬 microscope
🔭 telescope
📡 satellite antenna
💉 syringe vaccine injection
🩸 drop of blood
💊 pill medicine
🩹 adhesive bandage
🩼 crutch
🩺 stethoscope doctor
🩻 x ray
🚪 door
🛗 elevator
🪞 mirror
🪟 window
🛏️ bed sleep sheets bedroom
🛋️ couch and lamp
🪑 chair
🚽 toilet
🪠 plunger
🚿 shower wash
🛁 bathtub
🪤 mouse trap
🪒 razor
🧴 lotion bottle
🧷 safety pin
🧹 broom clean cleaning sweep
🧺 basket laundry washing
🧻 roll of paper
🪣 bucket
🧼 bar of soap clean wash
🫧 bubbles
🪥 toothbrush teeth dentist brush
🧽 sponge clean cleaning
🧯 fire extinguisher
🛒 shopping trolley
🚬 smoking symbol smoking
⚰️ coffin
🪦 headstone
⚱️ funeral urn
🧿 nazar amulet
🪬 hamsa
🗿 moyai
🪧 placard
🪪 identification card
''',
  'Symbols': '''
🏧 automated teller machine
🚮 put litter in its place symbol
🚰 potable water symbol
♿ wheelchair symbol
🚹 mens symbol
🚺 womens symbol
🚻 restroom
🚼 baby symbol
🚾 water closet
🛂 passport control
🛃 customs
🛄 baggage claim
🛅 left luggage
⚠️ warning sign
🚸 children crossing
⛔ no entry
🚫 no entry sign
🚳 no bicycles
🚭 no smoking symbol quit smoking
🚯 do not litter symbol
🚱 non potable water symbol
🚷 no pedestrians
📵 no mobile phones
🔞 no one under eighteen symbol
☢️ radioactive sign
☣️ biohazard sign
⬆️ upwards black arrow
↗️ north east arrow
➡️ black rightwards arrow
↘️ south east arrow
⬇️ downwards black arrow
↙️ south west arrow
⬅️ leftwards black arrow
↖️ north west arrow
↕️ up down arrow
↔️ left right arrow
↩️ leftwards arrow hook
↪️ rightwards arrow hook
⤴️ arrow pointing rightwards then curving upwards
⤵️ arrow pointing rightwards then curving downwards
🔃 clockwise downwards and upwards open circle arrows
🔄 anticlockwise downwards and upwards open circle arrows
🔙 back leftwards arrow above
🔚 end leftwards arrow above
🔛 on exclamation mark left right arrow above
🔜 soon rightwards arrow above
🔝 top upwards arrow above
🛐 place of worship
⚛️ atom symbol
🕉️ om symbol
✡️ star of david
☸️ wheel of dharma
☯️ yin yang
✝️ latin cross
☦️ orthodox cross
☪️ star and crescent
☮️ peace symbol
🕎 menorah nine branches
🔯 six pointed star middle dot
♈ aries
♉ taurus
♊ gemini
♋ cancer
♌ leo
♍ virgo
♎ libra
♏ scorpius
♐ sagittarius
♑ capricorn
♒ aquarius
♓ pisces
⛎ ophiuchus
🔀 twisted rightwards arrows
🔁 clockwise rightwards and leftwards open circle arrows
🔂 clockwise rightwards and leftwards open circle arrows circled one overlay
▶️ black right pointing triangle
⏩ black right pointing double triangle
⏭️ black right pointing double triangle vertical bar
⏯️ black right pointing triangle double vertical bar
◀️ black left pointing triangle
⏪ black left pointing double triangle
⏮️ black left pointing double triangle vertical bar
🔼 up pointing small red triangle
⏫ black up pointing double triangle
🔽 down pointing small red triangle
⏬ black down pointing double triangle
⏸️ double vertical bar
⏹️ black square for stop
⏺️ black circle for record
⏏️ eject symbol
🎦 cinema
🔅 low brightness symbol
🔆 high brightness symbol
📶 antenna bars
📳 vibration mode
📴 mobile phone off
♀️ female sign
♂️ male sign
⚧️ male stroke and male and female sign
✖️ heavy multiplication x
➕ heavy plus sign
➖ heavy minus sign
➗ heavy division sign
🟰 heavy equals sign
♾️ permanent paper sign
‼️ double exclamation mark
⁉️ exclamation question mark
❓ black question mark ornament
❔ white question mark ornament
❕ white exclamation mark ornament
❗ heavy exclamation mark symbol
〰️ wavy dash
💱 currency exchange
💲 heavy dollar sign
⚕️ staff of aesculapius
♻️ black universal recycling symbol
⚜️ fleur de lis
🔱 trident emblem
📛 name badge
🔰 japanese symbol for beginner
⭕ heavy large circle
✅ white heavy check mark done yes
☑️ ballot box check
✔️ heavy check mark
❌ cross mark no
❎ negative squared cross mark
➰ curly loop
➿ double curly loop
〽️ part alternation mark
✳️ eight spoked asterisk
✴️ eight pointed black star
❇️ sparkle
🔟 keycap ten
🔠 input symbol for latin capital letters
🔡 input symbol for latin small letters
🔢 input symbol for numbers
🔣 input symbol for symbols
🔤 input symbol for latin letters
🅰️ negative squared latin capital letter a
🆎 negative squared ab
🅱️ negative squared latin capital letter b
🆑 squared cl
🆒 squared cool
🆓 squared free
ℹ️ information source
🆔 squared id
Ⓜ️ circled latin capital letter m
🆕 squared new
🆖 squared ng
🅾️ negative squared latin capital letter o
🆗 squared ok
🅿️ negative squared latin capital letter p
🆘 squared sos
🆙 squared up exclamation mark
🆚 squared vs
🈁 squared katakana koko
🈂️ squared katakana sa
🈷️ squared cjk unified ideograph 6708
🈶 squared cjk unified ideograph 6709
🈯 squared cjk unified ideograph 6307
🉐 circled ideograph advantage
🈹 squared cjk unified ideograph 5272
🈚 squared cjk unified ideograph 7121
🈲 squared cjk unified ideograph 7981
🉑 circled ideograph accept
🈸 squared cjk unified ideograph 7533
🈴 squared cjk unified ideograph 5408
🈳 squared cjk unified ideograph 7a7a
㊗️ circled ideograph congratulation
㊙️ circled ideograph secret
🈺 squared cjk unified ideograph 55b6
🈵 squared cjk unified ideograph 6e80
🔴 large red circle
🟠 large orange circle
🟡 large yellow circle
🟢 large green circle
🔵 large blue circle
🟣 large purple circle
🟤 large brown circle
⚫ medium black circle
⚪ medium white circle
🟥 large red square
🟧 large orange square
🟨 large yellow square
🟩 large green square
🟦 large blue square
🟪 large purple square
🟫 large brown square
⬛ black large square
⬜ white large square
◼️ black medium square
◻️ white medium square
◾ black medium small square
◽ white medium small square
▪️ black small square
▫️ white small square
🔶 large orange diamond
🔷 large blue diamond
🔸 small orange diamond
🔹 small blue diamond
🔺 up pointing red triangle
🔻 down pointing red triangle
💠 diamond shape a dot inside
🔘 radio button
🔳 white square button
🔲 black square button
🏁 chequered flag
🚩 triangular flag on post
🎌 crossed flags
🏴 waving black flag
🏳️ waving white flag
🏳️‍🌈 rainbow flag pride
🏴‍☠️ pirate flag
''',
};
