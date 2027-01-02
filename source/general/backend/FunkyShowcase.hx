package general.backend;

import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.geom.Point;
import openfl.geom.Rectangle;

import flixel.graphics.FlxGraphic;

/**
 * Pictures for the loading screen, taken from the mods installed on this device:
 * the characters their weeks are played against, and any .png the player puts in
 * `mods/loadingArt/` (or `mods/<mod>/images/loadingArt/`).
 *
 * Nothing is bundled with the game. Only small cut-outs are kept in memory, and
 * at most a few large sprite sheets are ever opened.
 */
class FunkyShowcase
{
	static inline final MAX_KEPT:Int = 8;
	static inline final MAX_PER_MOD:Int = 12;
	static inline final KEPT_HEIGHT:Float = 420;

	static var waiting:Array<ShowcaseEntry> = null;
	static var kept:Array<ShowcaseEntry> = [];
	static var modList:String = null;

	/**
	 * Up to `count` pictures from different mods. With `loadNew`, one more is read
	 * from storage first, so the choice grows while songs are loading.
	 */
	public static function pick(count:Int, loadNew:Bool = false):Array<ShowcaseEntry>
	{
		refresh();
		if (loadNew || kept.length == 0)
			loadOne();

		final pool:Array<ShowcaseEntry> = kept.copy();
		final chosen:Array<ShowcaseEntry> = [];
		while (chosen.length < count && pool.length > 0)
		{
			final entry:ShowcaseEntry = pool.splice(FlxG.random.int(0, pool.length - 1), 1)[0];
			chosen.push(entry);
			// Show two different mods when there are two to show.
			if (pool.filter(other -> other.source != entry.source).length > 0)
			{
				var i:Int = pool.length;
				while (i-- > 0)
					if (pool[i].source == entry.source)
						pool.splice(i, 1);
			}
		}
		return chosen;
	}

	/** Read a few pictures ahead of time, while a short pause does not matter. */
	public static function warm(count:Int):Void
	{
		refresh();
		while (kept.length < count && loadOne()) {}
	}

	/** A graphic for a picked entry. The kept bitmap stays ours; Flixel gets a copy. */
	public static function graphic(entry:ShowcaseEntry):FlxGraphic
	{
		final key:String = 'showcase:' + entry.path + ':' + entry.prefix;
		var result:FlxGraphic = FlxG.bitmap.get(key);
		if (result == null || result.bitmap == null)
			result = FlxG.bitmap.add(entry.picture.clone(), false, key);
		return result;
	}

	/** Start over when mods are switched on or off. */
	static function refresh():Void
	{
		#if MODS_ALLOWED
		final enabled:Array<String> = Mods.parseList().enabled;
		final now:String = enabled.join('|');
		if (now == modList)
			return;
		modList = now;
		kept = [];
		waiting = [];
		try
		{
			addPictures(Paths.mods('loadingArt/'), 'My pictures');
			for (mod in enabled)
				addMod(mod);
		}
		catch (e:Dynamic)
		{
			trace('FunkyShowcase: could not look through the mods: $e');
		}
		#end
	}

	static function loadOne():Bool
	{
		while (waiting != null && waiting.length > 0)
		{
			final entry:ShowcaseEntry = waiting.splice(FlxG.random.int(0, waiting.length - 1), 1)[0];
			try
			{
				entry.picture = entry.atlas == null ? shrink(BitmapData.fromFile(entry.path)) : cutFrame(entry);
			}
			catch (e:Dynamic)
			{
				trace('FunkyShowcase: skipped ${entry.path}: $e');
			}
			if (entry.picture == null)
				continue;

			kept.push(entry);
			if (kept.length > MAX_KEPT)
			{
				// Back in the queue, so it can come round again later.
				final old:ShowcaseEntry = kept.shift();
				old.picture = null;
				waiting.push(old);
			}
			return true;
		}
		return false;
	}

	#if MODS_ALLOWED
	static function addPictures(folder:String, source:String):Void
	{
		if (!FileSystem.exists(folder) || !FileSystem.isDirectory(folder))
			return;
		for (file in FileSystem.readDirectory(folder))
			if (StringTools.endsWith(file.toLowerCase(), '.png'))
				waiting.push({path: folder + file, source: source});
	}

	static function addMod(mod:String):Void
	{
		final root:String = Paths.mods('$mod/');
		var title:String = mod;
		final pack:Dynamic = Mods.getPack(mod);
		if (pack != null && pack.name != null && pack.name != '')
			title = pack.name;

		addPictures(root + 'images/loadingArt/', title);

		// The opponents of the mod's weeks are its stars.
		final names:Array<String> = [];
		function consider(name:Dynamic):Void
		{
			if (name == null)
				return;
			final id:String = Std.string(name);
			final lower:String = id.toLowerCase();
			if (id == '' || names.contains(id) || StringTools.startsWith(lower, 'bf') || StringTools.startsWith(lower, 'gf'))
				return;
			if (FileSystem.exists(root + 'characters/$id.json'))
				names.push(id);
		}

		final weeks:String = root + 'weeks/';
		if (FileSystem.exists(weeks) && FileSystem.isDirectory(weeks))
		{
			for (file in FileSystem.readDirectory(weeks))
			{
				if (!StringTools.endsWith(file, '.json'))
					continue;
				try
				{
					final week:Dynamic = tjson.TJSON.parse(File.getContent(weeks + file));
					final songs:Array<Dynamic> = week.songs;
					for (song in songs)
						consider(song[1]);
					final shown:Array<Dynamic> = week.weekCharacters;
					if (shown != null)
						consider(shown[0]);
				}
				catch (e:Dynamic) {}
			}
		}

		// A mod without weeks: take whatever characters it has.
		final characters:String = root + 'characters/';
		if (names.length == 0 && FileSystem.exists(characters) && FileSystem.isDirectory(characters))
			for (file in FileSystem.readDirectory(characters))
				if (StringTools.endsWith(file, '.json'))
					consider(file.substr(0, file.length - 5));

		var added:Int = 0;
		for (name in names)
		{
			if (added >= MAX_PER_MOD)
				break;
			try
			{
				final entry:ShowcaseEntry = character(root, name, title);
				if (entry != null)
				{
					waiting.push(entry);
					added++;
				}
			}
			catch (e:Dynamic) {}
		}
	}

	/** Where a Psych character's standing pose is. Null if it is not a plain sprite sheet. */
	static function character(root:String, name:String, source:String):ShowcaseEntry
	{
		final json:Dynamic = tjson.TJSON.parse(File.getContent(root + 'characters/$name.json'));
		final animations:Array<Dynamic> = json.animations;
		if (animations == null || animations.length == 0 || json.image == null)
			return null;

		var standing:Dynamic = animations[0];
		for (wanted in ['danceLeft', 'idle'])
			for (anim in animations)
				if (anim.anim == wanted)
					standing = anim;

		for (image in Std.string(json.image).split(','))
		{
			final base:String = 'images/' + StringTools.trim(image);
			for (folder in [root, Paths.mods()])
				if (FileSystem.exists(folder + base + '.png') && FileSystem.exists(folder + base + '.xml'))
					return {
						path: folder + base + '.png',
						atlas: folder + base + '.xml',
						prefix: Std.string(standing.name),
						flip: json.flip_x == true,
						source: source
					};
		}
		return null;
	}
	#end

	/** Copy one frame out of a Sparrow sprite sheet. */
	static function cutFrame(entry:ShowcaseEntry):BitmapData
	{
		var text:String = File.getContent(entry.atlas);
		final start:Int = text.indexOf('<');
		if (start > 0)
			text = text.substr(start); // some files start with a byte order mark

		var frame:Xml = null;
		var frameName:String = null;
		for (node in Xml.parse(text).firstElement().elementsNamed('SubTexture'))
		{
			final name:String = node.get('name');
			if (name != null && StringTools.startsWith(name, entry.prefix) && (frameName == null || name < frameName))
			{
				frame = node;
				frameName = name;
			}
		}
		if (frame == null)
			return null;

		final x:Float = Std.parseFloat(frame.get('x'));
		final y:Float = Std.parseFloat(frame.get('y'));
		final width:Int = Std.int(Std.parseFloat(frame.get('width')));
		final height:Int = Std.int(Std.parseFloat(frame.get('height')));
		if (width <= 0 || height <= 0)
			return null;

		final sheet:BitmapData = BitmapData.fromFile(entry.path);
		if (sheet == null)
			return null;

		var cut:BitmapData;
		if (frame.get('rotated') == 'true')
		{
			// Stored on its side: turn it back.
			cut = new BitmapData(height, width, true, 0);
			final turn:Matrix = new Matrix(0, -1, 1, 0, -y, x + width);
			cut.draw(sheet, turn);
		}
		else
		{
			cut = new BitmapData(width, height, true, 0);
			cut.copyPixels(sheet, new Rectangle(x, y, width, height), new Point());
		}
		sheet.dispose();
		return shrink(cut);
	}

	static function shrink(picture:BitmapData):BitmapData
	{
		if (picture == null || picture.height <= KEPT_HEIGHT)
			return picture;
		final size:Float = KEPT_HEIGHT / picture.height;
		final small:BitmapData = new BitmapData(Std.int(Math.max(1, picture.width * size)), Std.int(KEPT_HEIGHT), true, 0);
		small.draw(picture, new Matrix(size, 0, 0, size), null, null, null, true);
		picture.dispose();
		return small;
	}
}

typedef ShowcaseEntry =
{
	var path:String;
	/** Name of the mod it came from. */
	var source:String;
	@:optional var atlas:String;
	@:optional var prefix:String;
	@:optional var flip:Bool;
	@:optional var picture:BitmapData;
}
