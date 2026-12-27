package games.backend;

import games.objects.Note;

/**
 * Player-chosen arrow size, spacing and height.
 * Only applies while a song is being played, so editors and menus keep their normal layout.
 */
class ArrowSettings
{
	public static var active:Bool = false;

	public static var size(get, never):Float;
	public static var spacing(get, never):Float;
	public static var height(get, never):Float;

	static function get_size():Float
		return active ? ClientPrefs.data.arrowSize / 100 : 1;

	static function get_spacing():Float
		return active ? ClientPrefs.data.arrowSpacing / 100 : 1;

	static function get_height():Float
		return active ? ClientPrefs.data.arrowHeight : 0;

	/** Extra x offset that widens or narrows a row of receptors around its own middle. */
	public static function spacingOffset(noteData:Int, step:Float, first:Int, last:Int):Float
		return (noteData - (first + last) / 2) * step * (spacing - 1);

	/** Receptor y position. A positive height moves arrows toward the middle of the screen. */
	public static function strumY(downScroll:Bool):Float
	{
		if (!downScroll) return 50 + height;
		// keep the same bottom margin when the arrows are bigger or smaller
		return FlxG.height - 150 - Note.swagWidth * (size - 1) - height;
	}
}
