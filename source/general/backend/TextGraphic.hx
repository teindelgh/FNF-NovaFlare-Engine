package general.backend;

import flixel.graphics.FlxGraphic;

/** Words as a picture, for menu art that a week or difficulty does not come with. */
class TextGraphic
{
	public static function make(text:String, size:Int, maxWidth:Int):FlxGraphic
	{
		final key:String = 'text-art:$size:$maxWidth:$text';
		var graphic:FlxGraphic = FlxG.bitmap.get(key);
		if (graphic != null && graphic.bitmap != null)
			return graphic;

		var label:FlxText = new FlxText(0, 0, 0, text.toUpperCase(), size);
		label.setFormat(Paths.font('montserrat.ttf'), size, FlxColor.WHITE, CENTER, OUTLINE, 0xFF1C0730);
		label.borderSize = 3;
		if (label.width > maxWidth)
		{
			label.fieldWidth = maxWidth; // wraps onto more lines
			// Smaller letters for long names, so they stay readable on two lines.
			while (label.height > label.size * 2.9 && label.size > 20)
				label.size -= 2;
		}
		label.drawFrame(true);
		graphic = FlxG.bitmap.add(label.pixels.clone(), false, key);
		label.destroy();
		return graphic;
	}
}
