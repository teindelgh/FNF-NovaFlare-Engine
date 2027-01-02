package states.mainMenuState;

import flixel.graphics.frames.FlxFrame;

/**
 * A main menu button placed by the picture you actually see: `x` is its left
 * edge and `centerY` its middle, however a (modded) spritesheet is padded or
 * trimmed. Placing by the untrimmed frame pushed modded buttons off the screen.
 *
 * `width` and `height` are the visible size too, so touches match the picture.
 * Call `place()` after moving the button or changing its animation, and never
 * `updateHitbox()` or `centerOffsets()`.
 */
class MainMenuItem extends FlxSprite
{
	public var centerY:Float = 0;
	public var fitScale:Float = 0.6;
	/** Beat bounce, on top of fitScale. */
	public var pulse:Float = 1;

	/** Pick the scale, no bigger than `largest`, that keeps both animations inside the box. */
	public function fit(largest:Float, maxWidth:Float, maxHeight:Float):Void
	{
		var widest:Float = 1;
		var tallest:Float = 1;
		for (name in ['idle', 'selected'])
		{
			final picture:FlxFrame = firstFrame(name);
			if (picture == null)
				continue;
			widest = Math.max(widest, shownWidth(picture));
			tallest = Math.max(tallest, shownHeight(picture));
		}
		fitScale = Math.min(largest, Math.min(maxWidth / widest, maxHeight / tallest));
	}

	public function place():Void
	{
		// The first frame is the anchor, so the animation itself still moves.
		var picture:FlxFrame = animation.curAnim != null ? firstFrame(animation.curAnim.name) : null;
		if (picture == null)
			picture = frame;
		if (picture == null)
			return;

		final size:Float = fitScale * pulse;
		scale.set(size, size);
		origin.set(frameWidth * 0.5, frameHeight * 0.5);
		offset.set(origin.x * (1 - size) + picture.offset.x * size, origin.y * (1 - size) + picture.offset.y * size);
		width = shownWidth(picture) * size;
		height = shownHeight(picture) * size;
		y = centerY - height / 2;
	}

	function firstFrame(name:String):FlxFrame
	{
		final anim = animation.getByName(name);
		if (anim == null || frames == null || anim.frames.length == 0)
			return null;
		return frames.frames[anim.frames[0]];
	}

	// Rotated frames are stored sideways in the spritesheet.
	static inline function shownWidth(picture:FlxFrame):Float
		return picture.angle == 0 ? picture.frame.width : picture.frame.height;

	static inline function shownHeight(picture:FlxFrame):Float
		return picture.angle == 0 ? picture.frame.height : picture.frame.width;
}
