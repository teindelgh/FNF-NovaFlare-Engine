package general.backend;

import flixel.system.scaleModes.BaseScaleMode;

/**
 * How the 1280x720 game is fitted to the device screen.
 * Fit: whole picture, bars on the leftover space (engine default).
 * Stretch: fills the screen, picture is distorted.
 * Zoom: fills the screen, keeps proportions, crops the edges.
 * Balanced: half stretch, half crop.
 */
class ScreenScaleMode extends BaseScaleMode
{
	override function updateGameSize(Width:Int, Height:Int):Void
	{
		final fillX:Float = Width / FlxG.width;
		final fillY:Float = Height / FlxG.height;
		var scaleX:Float = Math.min(fillX, fillY);
		var scaleY:Float = scaleX;

		switch (ClientPrefs.data != null ? ClientPrefs.data.screenMode : 'Fit')
		{
			case 'Stretch':
				scaleX = fillX;
				scaleY = fillY;
			case 'Zoom':
				scaleX = scaleY = Math.max(fillX, fillY);
			case 'Balanced':
				final middle:Float = Math.sqrt(fillX * fillY);
				scaleX = Math.max(fillX, middle);
				scaleY = Math.max(fillY, middle);
		}

		gameSize.set(Math.ceil(FlxG.width * scaleX), Math.ceil(FlxG.height * scaleY));
	}

	/** Re-run the scale mode after the setting changes. */
	public static function refresh():Void
	{
		if (Std.isOfType(FlxG.scaleMode, ScreenScaleMode))
			FlxG.scaleMode = FlxG.scaleMode;
	}
}
