package games.objects;

/** Black strip behind the player's receptors. Follows them if a script moves them. */
class LaneUnderlay extends FlxSprite
{
	static inline var PADDING:Float = 10;

	var strums:FlxTypedGroup<StrumNote>;

	public function new()
	{
		super();
		makeGraphic(1, 1, FlxColor.BLACK);
		origin.set(0, 0);
		scrollFactor.set();
		visible = false;
	}

	public function follow(group:FlxTypedGroup<StrumNote>):Void
		strums = group;

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		if (strums == null || strums.length == 0)
		{
			visible = false;
			return;
		}

		var left:Float = Math.POSITIVE_INFINITY;
		var right:Float = Math.NEGATIVE_INFINITY;
		var strumAlpha:Float = 0;
		for (strum in strums.members)
		{
			if (strum == null || !strum.visible) continue;
			left = Math.min(left, strum.x);
			right = Math.max(right, strum.x + strum.width);
			strumAlpha = Math.max(strumAlpha, strum.alpha);
		}

		visible = right > left && strumAlpha > 0;
		if (!visible) return;

		// taller than the screen so camera zooms never show the ends
		setPosition(left - PADDING, -FlxG.height / 2);
		scale.set(right - left + PADDING * 2, FlxG.height * 2);
		width = scale.x;
		height = scale.y;
		alpha = ClientPrefs.data.underlayAlpha * Math.min(strumAlpha, 1);
	}
}
