// Funky Friday: title, main menu, story mode and loading screens.
// Works on the app as it is now; no new APK needed.
// Keep the mod folder named "FunkyFriday".
// A newer app with these changes built in is detected, and the mod then does nothing.

import states.titleState.TitleState;
import states.mainMenuState.MainMenuState;
import states.storyMenuState.StoryMenuState;
import states.loadingState.LoadingState;
import general.backend.CustomFadeTransition;
import games.backend.WeekData;
import openfl.display.BitmapData;
import openfl.utils.Assets as AppAssets;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;
import flixel.graphics.frames.FlxAtlasFrames;
import flixel.math.FlxRect;
import general.backend.Mods;
import tjson.TJSON;
import Xml;

var folder = Paths.mods('FunkyFriday/images/funkyfriday/');

var builtIn = AppAssets.exists('assets/shared/images/funkyfriday/logo.png');
var lastState = null;
var lastSub = null;
var age = 0.0;
var ready = false;
var swept = 0;
var failed = [];

var titleLogo = null;
var titlePrompt = null;
var titleGirl = null;
var titleBoy = null;
var lastBeat = -1;
var loadingBar = null;
var fadeParts = [];
var waiting = null;
var kept = [];
var modList = null;
var menuLogo = null;
var loadingText = null;
var fadeBg = null;
var shownWeek = -1;
var trackPanel = null;
var trackTitle = null;

// ---------------------------------------------------------------- helpers

// A problem in one screen must not switch the other screens off.
function report(where, error) {
	if (failed.indexOf(where) == -1) {
		failed.push(where);
		trace('[FunkyFriday] ' + where + ': ' + error);
	}
}

// Read straight from this mod's folder, so other mods cannot replace the art.
function art(name) {
	var key = 'funkyfriday-mod:' + name;
	var graphic = FlxG.bitmap.get(key);
	if (graphic != null && graphic.bitmap != null)
		return graphic;
	var path = folder + name + '.png';
	if (!FileSystem.exists(path))
		return null;
	return FlxG.bitmap.add(BitmapData.fromFile(path), false, key);
}

// Keeps logos in shape when "Hide Black Bars" stretches the picture.
function widthFix() {
	var scale = FlxG.scaleMode.scale;
	return (scale.x > 0 && scale.y > 0) ? scale.y / scale.x : 1.0;
}

function picture(name) {
	var sprite = new FlxSprite(0, 0);
	var graphic = art(name);
	if (graphic != null)
		sprite.loadGraphic(graphic);
	else
		sprite.visible = false;
	sprite.antialiasing = ClientPrefs.data.antialiasing;
	sprite.scrollFactor.set(0, 0);
	return sprite;
}

function sizedTo(name, width) {
	var sprite = picture(name);
	var scale = width / sprite.frameWidth;
	sprite.scale.set(scale * widthFix(), scale);
	sprite.updateHitbox();
	return sprite;
}

// Fills the screen without distorting: a stretched phone shows all of it.
function cover(sprite) {
	var tall = FlxG.height / sprite.frameHeight;
	var wide = tall * widthFix();
	if (sprite.frameWidth * wide < FlxG.width)
		wide = FlxG.width / sprite.frameWidth;
	sprite.scale.set(wide, tall);
	sprite.updateHitbox();
}

function backdrop(name) {
	var sprite = picture(name);
	cover(sprite);
	sprite.x = (FlxG.width - sprite.width) / 2;
	return sprite;
}

function centred(sprite, centreX, centreY) {
	sprite.x = centreX - sprite.width / 2;
	sprite.y = centreY - sprite.height / 2;
}

// ---------------------------------------------------------------- old name

function renameText(item) {
	var text = item.text;
	if (text == null)
		return;
	if (text.indexOf('NF ENGINE V') != -1 || text.indexOf('LOADING . .') != -1) {
		item.text = '';
		return;
	}
	var changed = false;
	for (old in ['NovaFlare Engine', 'Nova Flare Engine', 'NovaFlare', 'NF ENGINE']) {
		if (text.indexOf(old) != -1) {
			text = text.split(old).join('Funky Friday');
			changed = true;
		}
	}
	if (changed)
		item.text = text;
}

function sweep(group, depth) {
	if (group == null || depth > 6)
		return;
	var members = group.members;
	if (members == null)
		return;
	for (item in members) {
		if (item == null)
			continue;
		if (Std.isOfType(item, FlxText))
			renameText(item);
		else if (Reflect.hasField(item, 'members') || Reflect.getProperty(item, 'members') != null)
			sweep(item, depth + 1);
	}
}

// ---------------------------------------------------------------- title

// A game character standing `aside` from the middle with its feet at `floor`.
// Read from inside the app, so other mods cannot replace it.
function gameDancer(sheet, aside, shown, floor, prefix) {
	var base = 'assets/shared/images/' + sheet;
	if (!AppAssets.exists(base + '.png'))
		return null;
	var key = 'funkyfriday-game:' + sheet;
	var graphic = FlxG.bitmap.get(key);
	if (graphic == null || graphic.bitmap == null)
		graphic = FlxG.bitmap.add(AppAssets.getBitmapData(base + '.png', false), false, key);
	var frames = FlxAtlasFrames.fromSparrow(graphic, AppAssets.getText(base + '.xml'));
	var pose = frames.frames[0];
	if (prefix != null) {
		for (frame in frames.frames) {
			if (StringTools.startsWith(frame.name, prefix)) {
				pose = frame;
				break;
			}
		}
	}
	var size = shown / pose.frame.width;
	var half = shown * widthFix() / 2;
	var middle = Math.max(half + 8, Math.min(FlxG.width - half - 8, FlxG.width / 2 + aside * widthFix()));
	var sprite = new FlxSprite(0, 0);
	sprite.frames = frames;
	sprite.antialiasing = ClientPrefs.data.antialiasing;
	sprite.origin.set(0, 0);
	sprite.scale.set(size * widthFix(), size);
	sprite.x = middle - half - pose.offset.x * size * widthFix();
	sprite.y = floor - (pose.offset.y + pose.frame.height) * size;
	return sprite;
}

function title(state) {
	if (!ready) {
		if (state.logoBl == null)
			return;
		// The intro words are drawn by the game; go straight to the title.
		if (!state.skippedIntro)
			state.skipIntro();
		warm(2);
		state.add(backdrop('titleBg'));
		titleGirl = gameDancer('gfDanceTitle', -490, 420, 698, null);
		if (titleGirl != null) {
			titleGirl.animation.addByIndices('left', 'gfDance', [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], '', 24, false);
			titleGirl.animation.addByIndices('right', 'gfDance', [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], '', 24, false);
			titleGirl.animation.play('left');
			state.add(titleGirl);
		}
		titleBoy = gameDancer('characters/BOYFRIEND', 480, 330, 694, 'BF idle dance');
		if (titleBoy != null) {
			titleBoy.animation.addByPrefix('idle', 'BF idle dance', 24, false);
			titleBoy.animation.play('idle');
			state.add(titleBoy);
		}
		titleLogo = sizedTo('logo', 728);
		titlePrompt = sizedTo('prompt', 638);
		state.add(titleLogo);
		state.add(titlePrompt);
		lastBeat = -1;
		ready = true;
	}
	var bpm = TitleState.bpm > 0 ? TitleState.bpm : 102;
	var time = FlxG.sound.music == null ? 0 : FlxG.sound.music.time;
	var beat = Math.floor(time / (60000 / bpm));
	if (beat != lastBeat) {
		lastBeat = beat;
		if (titleGirl != null)
			titleGirl.animation.play(beat % 2 == 0 ? 'left' : 'right', true);
		if (titleBoy != null && beat % 2 == 0)
			titleBoy.animation.play('idle', true);
	}
	centred(titleLogo, FlxG.width / 2, 238 + Math.sin(age * 2.2) * 6);
	centred(titlePrompt, FlxG.width / 2, 612);
	titlePrompt.alpha = state.transitioning ? (Math.floor(age * 12) % 2 == 0 ? 1 : 0.3) : 0.85 + Math.sin(age * 3) * 0.15;
}

// ---------------------------------------------------------------- main menu

function firstFrame(item, name) {
	var anim = item.animation.getByName(name);
	if (anim == null || item.frames == null || anim.frames.length == 0)
		return null;
	return item.frames.frames[anim.frames[0]];
}

function shownWidth(frame) {
	return frame.angle == 0 ? frame.frame.width : frame.frame.height;
}

function shownHeight(frame) {
	return frame.angle == 0 ? frame.frame.height : frame.frame.width;
}

// Places each button by the picture you actually see.
function placeButtons(state) {
	var items = state.menuItems.members;
	var count = items.length;
	if (count == 0)
		return;
	var slot = Math.min(110, 640 / count);
	for (i in 0...count) {
		var item = items[i];
		if (item == null || item.animation.curAnim == null)
			continue;
		var widest = 1.0;
		var tallest = 1.0;
		for (name in ['idle', 'selected']) {
			var frame = firstFrame(item, name);
			if (frame != null) {
				widest = Math.max(widest, shownWidth(frame));
				tallest = Math.max(tallest, shownHeight(frame));
			}
		}
		var size = Math.min(0.6, Math.min(560 / widest, (slot + 8) / tallest));
		var now = firstFrame(item, item.animation.curAnim.name);
		if (now == null)
			continue;
		item.scale.set(size, size);
		item.origin.set(item.frameWidth * 0.5, item.frameHeight * 0.5);
		item.offset.set(item.origin.x * (1 - size) + now.offset.x * size, item.origin.y * (1 - size) + now.offset.y * size);
		item.width = shownWidth(now) * size;
		item.height = shownHeight(now) * size;
		item.y = 345 + (i - (count - 1) / 2) * slot - item.height / 2;
	}
}

function mainMenu(state) {
	if (!ready) {
		if (state.menuItems == null)
			return;
		if (state.logoBl != null)
			state.logoBl.visible = false;
		menuLogo = sizedTo('logo', 560);
		state.add(menuLogo);
		sweep(state, 0);
		ready = true;
	}
	if (state.logoBl != null)
		state.logoBl.visible = false;
	placeButtons(state);
	var slide = Math.min(1, age / 0.6);
	centred(menuLogo, 900 + (1 - slide) * (1 - slide) * 700, 360);
}

// ---------------------------------------------------------------- story mode

function hasCharacter(name) {
	return name != null && name.length > 0 && Paths.fileExists('images/menucharacters/' + name + '.json', 'TEXT');
}

// A week without a title picture used to show the HaxeFlixel logo.
function nameAsPicture(item, name) {
	var label = new FlxText(0, 0, 0, name.toUpperCase(), 44);
	label.font = Paths.font('montserrat.ttf');
	label.alignment = 'center';
	if (label.width > 420) {
		label.fieldWidth = 420;
		while (label.height > label.size * 2.9 && label.size > 20)
			label.size = label.size - 2;
	}
	label.drawFrame(true);
	item.loadGraphic(label.pixels.clone());
	label.destroy();
}

function organiseWeeks(state) {
	var weeks = state.loadedWeeks;
	var items = state.grpWeekText.members;
	var count = weeks.length;
	if (count == 0 || items.length < count)
		return;

	// The game's own weeks keep their order. Then each mod's weeks together,
	// full weeks first and one-song weeks last.
	var rows = [];
	var order = 0;
	var folders = [];
	for (i in 0...count) {
		var week = weeks[i];
		var own = StringTools.startsWith(week.fullName, 'origin-') ? 0 : 1;
		var from = week.folder == null ? '' : week.folder;
		if (folders.indexOf(from) == -1)
			folders.push(from);
		rows.push({week: week, item: items[i], own: own, mod: folders.indexOf(from), single: week.songs.length < 2 ? 1 : 0, was: order});
		order++;
	}
	rows.sort(function(a, b) {
		if (a.own != b.own)
			return a.own - b.own;
		if (a.own == 1 && a.mod != b.mod)
			return a.mod - b.mod;
		if (a.own == 1 && a.single != b.single)
			return a.single - b.single;
		return a.was - b.was;
	});

	var names = [];
	var oldNames = WeekData.weeksList.copy();
	for (i in 0...count) {
		var row = rows[i];
		weeks[i] = row.week;
		items[i] = row.item;
		names.push(row.week.fullName);
	}
	// The game looks weeks up by their position in this list, so keep it in step.
	var list = WeekData.weeksList;
	for (name in oldNames)
		if (names.indexOf(name) == -1)
			names.push(name);
	if (names.length == list.length)
		for (i in 0...names.length)
			list[i] = names[i];

	var lockIndex = 0;
	var locks = state.grpLocks.members;
	for (i in 0...count) {
		var week = weeks[i];
		var item = items[i];
		WeekData.setDirectoryFromWeek(week);
		if (Paths.image('storymenu/' + week.fileName) == null) {
			var label = week.storyName;
			if (label == null || label.length == 0)
				label = week.weekName;
			nameAsPicture(item, label);
		}
		var shrink = Math.min(1, Math.min(380 / item.frameWidth, 110 / item.frameHeight));
		item.scale.set(shrink, shrink);
		item.updateHitbox();
		item.x = (FlxG.width - item.width) / 2;
		item.targetY = i;
		item.y = 452 + i * 120;
		if (state.weekIsLocked(week.fullName) && lockIndex < locks.length) {
			locks[lockIndex].ID = i;
			locks[lockIndex].x = item.x + item.width + 10;
			lockIndex++;
		}
	}
}

function weekArt(state) {
	var week = state.loadedWeeks[StoryMenuState.curWeek];
	if (week == null)
		return;
	WeekData.setDirectoryFromWeek(week);

	var characters = week.weekCharacters;
	var shown = state.grpWeekCharacters.members;
	for (i in 0...3) {
		var name = characters[i];
		var show = hasCharacter(name) && (i == 1 || name != characters[1]);
		if (shown[i] != null)
			shown[i].visible = show;
	}

	var background = week.weekBackground;
	if (background == null || background.length == 0 || Paths.image('menubackgrounds/menu_' + background) == null)
		state.bgSprite.visible = false;

	var list = state.txtTracklist;
	list.fieldWidth = 266; // long song names wrap inside the panel
	list.size = 28;
	while (list.height > 240 && list.size > 12)
		list.size = list.size - 2;
}

function storyMenu(state) {
	if (!ready) {
		if (state.grpWeekText == null || state.txtTracklist == null)
			return;
		ready = true;
		shownWeek = -1;

		// Arrows at a fixed place, so a wide week picture cannot push one off screen.
		state.leftArrow.x = FlxG.width - 440;
		state.leftArrow.y = 476;
		state.rightArrow.x = state.leftArrow.x + 376;
		state.rightArrow.y = state.leftArrow.y;

		// Characters move left, out from under the song list.
		var people = state.grpWeekCharacters.members;
		for (i in 0...people.length)
			people[i].x = 320 * (1 + i) - 260;

		organiseWeeks(state);
		StoryMenuState.curWeek = 0;
		state.changeWeek(0);
		state.changeDifficulty(0);

		// Song list in a panel at the top right, clear of the touch buttons.
		trackTitle = null;
		for (item in state.members) {
			if (item != null && Std.isOfType(item, FlxSprite) && item.graphic != null && item.graphic.key != null
				&& item.graphic.key.indexOf('Menu_Tracks') != -1)
				trackTitle = item;
		}
		if (trackTitle != null) {
			trackPanel = new FlxSprite(FlxG.width - 290, 66);
			trackPanel.makeGraphic(278, 330, 0xB4000000);
			state.insert(state.members.indexOf(trackTitle), trackPanel);
			trackTitle.x = FlxG.width - 151 - trackTitle.width / 2;
			trackTitle.y = 76;
		}
	}
	if (StoryMenuState.curWeek != shownWeek) {
		shownWeek = StoryMenuState.curWeek;
		weekArt(state);
	}
	var list = state.txtTracklist;
	list.x = FlxG.width - 151 - list.width / 2;
	list.y = 132;
	state.sprDifficulty.x = state.leftArrow.x + 60 + (308 - state.sprDifficulty.width) / 3;
}

// ---------------------------------------------------------------- characters

// Loading screens show the characters of your installed mods, and any .png
// in mods/loadingArt/ (or mods/<mod>/images/loadingArt/).
function addPictures(path, source) {
	if (!FileSystem.exists(path) || !FileSystem.isDirectory(path))
		return;
	for (file in FileSystem.readDirectory(path))
		if (StringTools.endsWith(file.toLowerCase(), '.png'))
			waiting.push({path: path + file, source: source, atlas: null, prefix: '', flip: false, picture: null});
}

function addName(names, root, name) {
	if (name == null)
		return;
	var id = '' + name;
	var lower = id.toLowerCase();
	if (id == '' || names.indexOf(id) != -1 || StringTools.startsWith(lower, 'bf') || StringTools.startsWith(lower, 'gf'))
		return;
	if (FileSystem.exists(root + 'characters/' + id + '.json'))
		names.push(id);
}

function addCharacter(root, name, source) {
	var json = TJSON.parse(File.getContent(root + 'characters/' + name + '.json'));
	var animations = json.animations;
	if (animations == null || animations.length == 0 || json.image == null)
		return false;
	var standing = animations[0];
	for (wanted in ['danceLeft', 'idle'])
		for (anim in animations)
			if (anim.anim == wanted)
				standing = anim;
	for (image in ('' + json.image).split(',')) {
		var base = 'images/' + StringTools.trim(image);
		for (home in [root, Paths.mods('')]) {
			if (FileSystem.exists(home + base + '.png') && FileSystem.exists(home + base + '.xml')) {
				waiting.push({path: home + base + '.png', source: source, atlas: home + base + '.xml',
					prefix: '' + standing.name, flip: json.flip_x == true, picture: null});
				return true;
			}
		}
	}
	return false;
}

function addMod(mod) {
	var root = Paths.mods(mod + '/');
	var called = mod;
	var pack = Mods.getPack(mod);
	if (pack != null && pack.name != null && pack.name != '')
		called = pack.name;
	addPictures(root + 'images/loadingArt/', called);

	var names = [];
	var weeks = root + 'weeks/';
	if (FileSystem.exists(weeks) && FileSystem.isDirectory(weeks)) {
		for (file in FileSystem.readDirectory(weeks)) {
			if (!StringTools.endsWith(file, '.json'))
				continue;
			try {
				var week = TJSON.parse(File.getContent(weeks + file));
				for (song in week.songs)
					addName(names, root, song[1]);
				if (week.weekCharacters != null)
					addName(names, root, week.weekCharacters[0]);
			} catch (e:Dynamic) {}
		}
	}
	var characters = root + 'characters/';
	if (names.length == 0 && FileSystem.exists(characters) && FileSystem.isDirectory(characters))
		for (file in FileSystem.readDirectory(characters))
			if (StringTools.endsWith(file, '.json'))
				addName(names, root, file.substr(0, file.length - 5));

	var added = 0;
	for (name in names) {
		if (added >= 12)
			break;
		try {
			if (addCharacter(root, name, called))
				added++;
		} catch (e:Dynamic) {}
	}
}

function refreshCharacters() {
	var enabled = Mods.parseList().enabled;
	var now = enabled.join('|');
	if (now == modList)
		return;
	modList = now;
	kept = [];
	waiting = [];
	try {
		addPictures(Paths.mods('loadingArt/'), 'My pictures');
		for (mod in enabled)
			if (mod != 'FunkyFriday')
				addMod(mod);
	} catch (e:Dynamic) {
		report('character list', e);
	}
}

function shrink(picture) {
	if (picture.height <= 420)
		return picture;
	var size = 420 / picture.height;
	var small = new BitmapData(Std.int(Math.max(1, picture.width * size)), 420, true, 0);
	small.draw(picture, new Matrix(size, 0, 0, size), null, null, null, true);
	picture.dispose();
	return small;
}

// Copy one frame out of a sprite sheet.
function cutFrame(entry) {
	var text = File.getContent(entry.atlas);
	var start = text.indexOf('<');
	if (start > 0)
		text = text.substr(start);
	var frame = null;
	var frameName = null;
	for (node in Xml.parse(text).firstElement().elementsNamed('SubTexture')) {
		var name = node.get('name');
		if (name != null && StringTools.startsWith(name, entry.prefix) && (frameName == null || name < frameName)) {
			frame = node;
			frameName = name;
		}
	}
	if (frame == null)
		return null;
	var x = Std.parseFloat(frame.get('x'));
	var y = Std.parseFloat(frame.get('y'));
	var width = Std.int(Std.parseFloat(frame.get('width')));
	var height = Std.int(Std.parseFloat(frame.get('height')));
	var sheet = BitmapData.fromFile(entry.path);
	if (sheet == null || width <= 0 || height <= 0)
		return null;
	var cut = null;
	if (frame.get('rotated') == 'true') {
		cut = new BitmapData(height, width, true, 0);
		cut.draw(sheet, new Matrix(0, -1, 1, 0, -y, x + width));
	} else {
		cut = new BitmapData(width, height, true, 0);
		cut.copyPixels(sheet, new Rectangle(x, y, width, height), new Point());
	}
	sheet.dispose();
	return shrink(cut);
}

function loadOne() {
	while (waiting != null && waiting.length > 0) {
		var entry = waiting.splice(FlxG.random.int(0, waiting.length - 1), 1)[0];
		try {
			entry.picture = entry.atlas == null ? shrink(BitmapData.fromFile(entry.path)) : cutFrame(entry);
		} catch (e:Dynamic) {
			report('picture ' + entry.path, e);
		}
		if (entry.picture == null)
			continue;
		kept.push(entry);
		if (kept.length > 8) {
			var old = kept.shift();
			old.picture = null;
			waiting.push(old);
		}
		return true;
	}
	return false;
}

function warm(count) {
	refreshCharacters();
	while (kept.length < count) {
		if (!loadOne())
			break;
	}
}

// Up to two pictures, from different mods when possible.
function pickTwo(loadNew) {
	refreshCharacters();
	if (loadNew || kept.length == 0)
		loadOne();
	var chosen = [];
	if (kept.length == 0)
		return chosen;
	var first = kept[FlxG.random.int(0, kept.length - 1)];
	chosen.push(first);
	var others = [for (entry in kept) if (entry != first && entry.source != first.source) entry];
	if (others.length == 0)
		others = [for (entry in kept) if (entry != first) entry];
	if (others.length > 0)
		chosen.push(others[FlxG.random.int(0, others.length - 1)]);
	return chosen;
}

function characterSprites(loadNew) {
	var sprites = [];
	var entries = pickTwo(loadNew);
	for (i in 0...entries.length) {
		var entry = entries[i];
		var key = 'funkyfriday-show:' + entry.path + ':' + entry.prefix;
		var graphic = FlxG.bitmap.get(key);
		if (graphic == null || graphic.bitmap == null)
			graphic = FlxG.bitmap.add(entry.picture.clone(), false, key);
		var sprite = new FlxSprite(0, 0);
		sprite.loadGraphic(graphic);
		sprite.antialiasing = ClientPrefs.data.antialiasing;
		sprite.scrollFactor.set(0, 0);
		var size = Math.min(360 / sprite.frameHeight, 340 / sprite.frameWidth);
		sprite.scale.set(size * widthFix(), size);
		sprite.updateHitbox();
		var right = i == 1;
		sprite.flipX = entry.flip != right;
		var middle = FlxG.width / 2 + (right ? 480 : -480) * widthFix();
		middle = Math.max(sprite.width / 2 + 8, Math.min(FlxG.width - sprite.width / 2 - 8, middle));
		sprite.x = middle - sprite.width / 2;
		sprite.y = 652 - sprite.height;
		sprites.push(sprite);

		var credit = new FlxText(0, 650, 400, entry.source, 18);
		credit.font = Paths.font('montserrat.ttf');
		credit.alignment = 'center';
		credit.scale.x = widthFix();
		credit.x = middle - credit.width / 2;
		credit.scrollFactor.set(0, 0);
		sprites.push(credit);
	}
	return sprites;
}

// ---------------------------------------------------------------- loading

function statusText(words) {
	var text = new FlxText(0, 600, 900, words, 30);
	text.font = Paths.mods('FunkyFriday/fonts/luckiestGuy.ttf');
	text.alignment = 'center';
	text.scale.x = widthFix();
	text.x = (FlxG.width - text.width) / 2;
	text.scrollFactor.set(0, 0);
	return text;
}

function bar(name, y) {
	var sprite = picture(name);
	sprite.x = (FlxG.width - sprite.width) / 2;
	sprite.y = y;
	sprite.scale.x = widthFix();
	return sprite;
}

function loadingLogo() {
	var logo = sizedTo('logo', 624);
	centred(logo, FlxG.width / 2, 300);
	return logo;
}

function loading(state) {
	if (!ready) {
		state.add(backdrop('loadingBg'));
		var people = [];
		try {
			people = characterSprites(true);
		} catch (e:Dynamic) {
			report('characters', e);
		}
		for (sprite in people)
			state.add(sprite);
		state.add(loadingLogo());
		state.add(bar('barBack', 548));
		loadingBar = bar('barFill', 559);
		state.add(loadingBar);
		loadingText = statusText('Loading game..');
		state.add(loadingText);
		ready = true;
	}
	var percent = state.curPercent;
	if (percent != null) {
		loadingText.text = 'Loading game.. ' + Std.int(percent * 100) + '%';
		loadingBar.clipRect = FlxRect.get(0, 0, loadingBar.frameWidth * Math.max(0, Math.min(1, percent)), loadingBar.frameHeight);
	}
}

// The short screen between menus: the same picture.
function fade(sub, fresh) {
	if (fresh) {
		fadeBg = null;
		fadeParts = [];
		var pictures = [];
		for (item in sub.members) {
			if (item == null)
				continue;
			if (Std.isOfType(item, FlxText))
				item.visible = false;
			else if (Std.isOfType(item, FlxSprite))
				pictures.push(item);
		}
		if (pictures.length == 0)
			return;
		// With "Move" there are two halves (right first, then left); keep one.
		fadeBg = pictures[pictures.length - 1];
		if (pictures.length > 1)
			pictures[0].visible = false;
		var graphic = art('loadingBg');
		if (graphic != null) {
			fadeBg.loadGraphic(graphic);
			cover(fadeBg);
			// Centred with the offset, because the slide moves x.
			fadeBg.offset.x += (fadeBg.width - FlxG.width) / 2;
		}
		var parts = [];
		try {
			parts = characterSprites(false);
		} catch (e:Dynamic) {
			report('characters', e);
		}
		parts.push(loadingLogo());
		if (ClientPrefs.data.customFadeText)
			parts.push(statusText('Loading game..'));
		for (part in parts) {
			fadeParts.push({sprite: part, x: part.x});
			sub.add(part);
		}
	}
	if (fadeBg != null) {
		for (part in fadeParts) {
			part.sprite.x = part.x + fadeBg.x;
			part.sprite.alpha = fadeBg.alpha;
		}
	}
}

// ---------------------------------------------------------------- driver

function onCreate() {
	if (builtIn)
		return;
	try {
		var icon = folder + 'cornerIcon.png';
		if (Main.watermark != null && FileSystem.exists(icon))
			Main.watermark.bitmapData = BitmapData.fromFile(icon);
	} catch (e:Dynamic) {
		report('corner icon', e);
	}
}

function onUpdatePost(elapsed) {
	var state = FlxG.state;
	if (builtIn || state == null)
		return;
	if (state != lastState) {
		lastState = state;
		lastSub = null;
		age = 0;
		ready = false;
		swept = 0;
	}
	age += elapsed;

	// The title has its own logo; the corner badge would cover the stage.
	if (Main.watermark != null)
		Main.watermark.visible = ClientPrefs.data.showWatermark && !Std.isOfType(state, TitleState);

	try {
		if (Std.isOfType(state, TitleState))
			title(state);
	} catch (e:Dynamic) {
		report('title', e);
	}
	try {
		if (Std.isOfType(state, MainMenuState))
			mainMenu(state);
	} catch (e:Dynamic) {
		report('main menu', e);
	}
	try {
		if (Std.isOfType(state, StoryMenuState))
			storyMenu(state);
	} catch (e:Dynamic) {
		report('story mode', e);
	}
	try {
		if (Std.isOfType(state, LoadingState))
			loading(state);
	} catch (e:Dynamic) {
		report('loading', e);
	}

	try {
		var sub = state.subState;
		while (sub != null && sub.subState != null)
			sub = sub.subState;
		var fresh = sub != lastSub;
		lastSub = sub;
		if (sub != null && Std.isOfType(sub, CustomFadeTransition))
			fade(sub, fresh);
		else if (sub != null && (fresh || Math.floor(age * 4) != Math.floor((age - elapsed) * 4)))
			sweep(sub, 0);
		// Menus can fill in text a moment after opening.
		if (swept < 2 && age > swept * 0.8 + 0.05) {
			swept++;
			sweep(state, 0);
		}
	} catch (e:Dynamic) {
		report('screens', e);
	}
}
