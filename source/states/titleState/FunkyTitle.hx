package states.titleState;

import general.backend.FunkyArt;

/**
 * The "Funky Friday" press-to-begin screen: a neon stage, the logo, and the
 * game's own Girlfriend and Boyfriend dancing to the music.
 * All of it is loaded with FunkyArt, so mods cannot replace it.
 */
class FunkyTitle extends flixel.group.FlxGroup
{
	static inline final LOGO_SIZE:Float = 0.7;

	var logo:FlxSprite;
	var prompt:FlxSprite;
	var girl:FlxSprite;
	var boy:FlxSprite;
	var time:Float = 0;
	var bump:Float = 0;
	var beats:Int = 0;
	var pressed:Bool = false;

	public function new()
	{
		super();

		var bg:FlxSprite = FunkyArt.sprite('titleBg');
		FunkyArt.cover(bg);
		add(bg);

		girl = dancer('gfDanceTitle', -490, 420, 698);
		if (girl != null)
		{
			girl.animation.addByIndices('left', 'gfDance', [30, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], '', 24, false);
			girl.animation.addByIndices('right', 'gfDance', [15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29], '', 24, false);
			girl.animation.play('left');
		}
		boy = dancer('characters/BOYFRIEND', 480, 330, 694, 'BF idle dance');
		if (boy != null)
		{
			boy.animation.addByPrefix('idle', 'BF idle dance', 24, false);
			boy.animation.play('idle');
		}

		// Logo and prompt are scaled around their middle, so no updateHitbox() here.
		logo = FunkyArt.sprite('logo');
		logo.setPosition((FlxG.width - logo.width) / 2, 238 - logo.height / 2);
		add(logo);

		prompt = FunkyArt.sprite('prompt');
		prompt.setPosition((FlxG.width - prompt.width) / 2, 612 - prompt.height / 2);
		add(prompt);

		resize();

		// The logo is on screen already; the corner badge would cover the stage.
		if (Main.watermark != null)
			Main.watermark.visible = false;
	}

	override function destroy():Void
	{
		if (Main.watermark != null)
			Main.watermark.visible = ClientPrefs.data.showWatermark;
		super.destroy();
	}

	/**
	 * A character standing `aside` from the middle, `shownWidth` wide, with its
	 * feet at `floor`. Measured on the picture itself, not its padding.
	 */
	function dancer(sheet:String, aside:Float, shownWidth:Float, floor:Float, ?prefix:String):FlxSprite
	{
		final frames = FunkyArt.atlas(sheet);
		if (frames == null)
			return null;

		var pose = frames.frames[0];
		if (prefix != null)
			for (frame in frames.frames)
				if (StringTools.startsWith(frame.name, prefix))
				{
					pose = frame;
					break;
				}

		final narrow:Float = FunkyArt.widthFix();
		final size:Float = shownWidth / pose.frame.width;
		var centre:Float = FlxG.width / 2 + aside * narrow;
		final half:Float = shownWidth * narrow / 2;
		centre = FlxMath.bound(centre, half + 8, FlxG.width - half - 8);

		final spr:FlxSprite = new FlxSprite();
		spr.frames = frames;
		spr.antialiasing = ClientPrefs.data.antialiasing;
		spr.origin.set(0, 0);
		spr.scale.set(size * narrow, size);
		spr.x = centre - half - pose.offset.x * size * narrow;
		spr.y = floor - (pose.offset.y + pose.frame.height) * size;
		add(spr);
		return spr;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		time += elapsed;
		bump = FlxMath.lerp(0, bump, Math.exp(-elapsed * 9));
		resize();

		if (pressed && ClientPrefs.data.flashing)
			prompt.visible = Std.int(time * 14) % 2 == 0;
	}

	function resize():Void
	{
		final narrow:Float = FunkyArt.widthFix();
		final logoSize:Float = LOGO_SIZE * (1 + bump);
		logo.scale.set(logoSize * narrow, logoSize);
		logo.angle = Math.sin(time * 1.1) * 1.2;

		final promptSize:Float = (pressed ? 0.9 : 0.84 + Math.sin(time * 4) * 0.025);
		prompt.scale.set(promptSize * narrow, promptSize);
	}

	/** Dance and bounce the logo in time with the music. */
	public function beat():Void
	{
		bump = 0.05;
		beats++;
		if (girl != null)
			girl.animation.play(beats % 2 == 0 ? 'left' : 'right', true);
		if (boy != null && beats % 2 == 0)
			boy.animation.play('idle', true);
	}

	/** The player asked to begin. */
	public function press():Void
	{
		pressed = true;
		time = 0;
	}
}
