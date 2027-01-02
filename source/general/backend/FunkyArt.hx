package general.backend;

import openfl.display.BitmapData;
import openfl.utils.Assets as OpenFlAssets;

import flixel.graphics.FlxGraphic;
import flixel.graphics.frames.FlxAtlasFrames;

/**
 * Loads the engine's own menu art without looking in any mod folder.
 * `Paths.image` lets the top mod replace a file, which is how mods ended up
 * changing the title logo and the loading screen.
 */
class FunkyArt
{
	/** Art of the Funky Friday title, from `assets/shared/images/funkyfriday/`. */
	public static function funky(name:String):FlxGraphic
		return shared('funkyfriday/$name');

	/** Any image in `assets/shared/images/`, mods ignored. Null if missing. */
	public static function shared(key:String):FlxGraphic
	{
		final cacheKey:String = 'engine-art:$key';
		var graphic:FlxGraphic = FlxG.bitmap.get(cacheKey);
		if (graphic != null && graphic.bitmap != null)
			return graphic;

		final path:String = Paths.getSharedPath('images/$key.png');
		var bitmap:BitmapData = null;
		// Never take a bitmap from OpenFL's cache: destroying the graphic later
		// would leave a dead bitmap behind for the next state.
		if (OpenFlAssets.exists(path, IMAGE))
			bitmap = OpenFlAssets.getBitmapData(path, false);
		#if sys
		else if (sys.FileSystem.exists(path))
			bitmap = BitmapData.fromFile(path);
		#end

		if (bitmap == null)
		{
			trace('FunkyArt: missing engine image $path');
			return null;
		}
		return FlxG.bitmap.add(bitmap, false, cacheKey);
	}

	/**
	 * Multiply a horizontal scale by this to keep logos and text in shape when
	 * the screen mode stretches the picture sideways.
	 */
	public static function widthFix():Float
	{
		final scale = FlxG.scaleMode.scale;
		return (scale.x > 0 && scale.y > 0) ? scale.y / scale.x : 1;
	}

	/** A Sparrow sprite sheet in `assets/shared/images/`, mods ignored. Null if missing. */
	public static function atlas(key:String):FlxAtlasFrames
	{
		final graphic:FlxGraphic = shared(key);
		final path:String = Paths.getSharedPath('images/$key.xml');
		var text:String = null;
		if (OpenFlAssets.exists(path))
			text = OpenFlAssets.getText(path);
		#if sys
		else if (sys.FileSystem.exists(path))
			text = sys.io.File.getContent(path);
		#end
		return (graphic == null || text == null) ? null : FlxAtlasFrames.fromSparrow(graphic, text);
	}

	/**
	 * Fill the screen with a wide scenery picture without distorting it: a
	 * stretched phone screen shows all of it, a 16:9 screen trims the sides.
	 */
	public static function cover(spr:FlxSprite):Void
	{
		if (spr.frameWidth <= 1)
			return;
		var tall:Float = FlxG.height / spr.frameHeight;
		var wide:Float = tall * widthFix();
		if (spr.frameWidth * wide < FlxG.width)
			wide = FlxG.width / spr.frameWidth;
		spr.scale.set(wide, tall);
		spr.updateHitbox();
		spr.setPosition((FlxG.width - spr.width) / 2, 0);
	}

	/** A sprite showing engine art; invisible instead of a placeholder if missing. */
	public static function sprite(name:String, x:Float = 0, y:Float = 0):FlxSprite
	{
		var spr:FlxSprite = new FlxSprite(x, y);
		final graphic:FlxGraphic = funky(name);
		if (graphic != null)
			spr.loadGraphic(graphic);
		else
		{
			spr.makeGraphic(1, 1, FlxColor.TRANSPARENT);
			spr.visible = false;
		}
		spr.antialiasing = ClientPrefs.data.antialiasing;
		return spr;
	}
}
