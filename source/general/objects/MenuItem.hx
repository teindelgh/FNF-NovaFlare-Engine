package general.objects;

class MenuItem extends FlxSprite
{
	public var targetY:Float = 0;

	public function new(x:Float, y:Float, weekName:String = '', ?label:String)
	{
		super(x, y);
		final art = Paths.image('storymenu/' + weekName);
		if (art != null)
			loadGraphic(art);
		else // a week without a title picture showed the HaxeFlixel logo
			loadGraphic(general.backend.TextGraphic.make(label != null && label.length > 0 ? label : weekName, 44, 380));
		antialiasing = ClientPrefs.data.antialiasing;
		// trace('Test added: ' + WeekData.getWeekNumber(weekNum) + ' (' + weekNum + ')');
	}

	/** Shrink oversized title pictures so they do not cover their neighbours. */
	public function fitInside(maxWidth:Float, maxHeight:Float):Void
	{
		final shrink:Float = Math.min(1, Math.min(maxWidth / frameWidth, maxHeight / frameHeight));
		scale.set(shrink, shrink);
		updateHitbox();
	}

	public var isFlashing(default, set):Bool = false;

	private var _flashingElapsed:Float = 0;
	final _flashColor = 0xFF33FFFF;
	final flashes_ps:Int = 6;

	public function set_isFlashing(value:Bool = true):Bool
	{
		isFlashing = value;
		_flashingElapsed = 0;
		color = (isFlashing) ? _flashColor : FlxColor.WHITE;
		return isFlashing;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		y = FlxMath.lerp((targetY * 120) + 480, y, Math.exp(-elapsed * 10.2));
		if (isFlashing)
		{
			_flashingElapsed += elapsed;
			color = (Math.floor(_flashingElapsed * FlxG.updateFramerate * flashes_ps) % 2 == 0) ? _flashColor : FlxColor.WHITE;
		}
	}
}
