package general.backend;

import flixel.group.FlxSpriteGroup;
import flixel.math.FlxRect;

/**
 * The game's one loading screen. Screen fades, song loading, the results screen
 * and the first-launch file copy all show this, so there is only one look.
 * Mods cannot replace its scenery or logo (see FunkyArt). The characters at the
 * sides come from the installed mods (see FunkyShowcase).
 */
class FunkyLoadingScreen extends FlxSpriteGroup
{
	static inline final LOGO_SIZE:Float = 0.6;

	/** The line under the logo. */
	public var status(default, set):String = '';

	/** 0 to 1 fills the bar. Below 0 hides it. */
	public var progress(default, set):Float = -1;

	var logo:FlxSprite;
	var barBack:FlxSprite;
	var barFill:FlxSprite;
	var label:FlxText;
	var dancers:Array<FlxSprite> = [];

	/** `songLoading` also fetches a new character, as there is time for it. */
	public function new(status:String = 'Loading game..', songLoading:Bool = false)
	{
		super();

		// Only seen if the picture is missing.
		var back:FlxSprite = new FlxSprite().makeGraphic(1, 1, 0xFF2B0657);
		back.scale.set(FlxG.width, FlxG.height);
		back.updateHitbox();
		add(back);

		var art:FlxSprite = FunkyArt.sprite('loadingBg');
		FunkyArt.cover(art);
		add(art);

		final narrow:Float = FunkyArt.widthFix();

		addDancers(songLoading, narrow);

		// Scaled around its middle, so no updateHitbox() here.
		logo = FunkyArt.sprite('logo');
		logo.setPosition((FlxG.width - logo.width) / 2, 300 - logo.height / 2);
		logo.scale.set(LOGO_SIZE * narrow, LOGO_SIZE);
		add(logo);

		barBack = FunkyArt.sprite('barBack');
		barBack.setPosition((FlxG.width - barBack.width) / 2, 548);
		barBack.scale.x = narrow;
		barBack.visible = false;
		add(barBack);

		barFill = FunkyArt.sprite('barFill');
		barFill.setPosition((FlxG.width - barFill.width) / 2, 559);
		barFill.scale.x = narrow;
		barFill.visible = false;
		add(barFill);

		label = new FlxText(0, 600, 900, '', 30);
		label.setFormat(Paths.font('luckiestGuy.ttf'), 30, FlxColor.WHITE, CENTER, OUTLINE, 0xFF16022C);
		label.borderSize = 3;
		label.antialiasing = ClientPrefs.data.antialiasing;
		label.scale.x = narrow;
		label.x = (FlxG.width - label.width) / 2;
		add(label);

		scrollFactor.set();
		this.status = status;
	}

	function addDancers(songLoading:Bool, narrow:Float):Void
	{
		var entries:Array<general.backend.FunkyShowcase.ShowcaseEntry> = [];
		try
		{
			entries = FunkyShowcase.pick(2, songLoading);
		}
		catch (e:Dynamic)
		{
			trace('FunkyLoadingScreen: no characters: $e');
		}

		for (i in 0...entries.length)
		{
			final entry = entries[i];
			final dancer:FlxSprite = new FlxSprite().loadGraphic(FunkyShowcase.graphic(entry));
			final size:Float = Math.min(360 / dancer.frameHeight, 340 / dancer.frameWidth);
			dancer.scale.set(size * narrow, size);
			dancer.updateHitbox();
			dancer.antialiasing = ClientPrefs.data.antialiasing;

			// Face the middle: sheets are drawn looking right unless marked flipped.
			final right:Bool = i == 1;
			dancer.flipX = (entry.flip == true) != right;

			var centre:Float = FlxG.width / 2 + (right ? 480 : -480) * narrow;
			centre = FlxMath.bound(centre, dancer.width / 2 + 8, FlxG.width - dancer.width / 2 - 8);
			dancer.setPosition(centre - dancer.width / 2, 652 - dancer.height);
			dancers.push(dancer);
			add(dancer);

			// Credit the mod the art belongs to.
			final credit:FlxText = new FlxText(0, 650, 400, entry.source, 18);
			credit.setFormat(Paths.font('montserrat.ttf'), 18, FlxColor.WHITE, CENTER, OUTLINE, 0xFF16022C);
			credit.borderSize = 2;
			credit.antialiasing = ClientPrefs.data.antialiasing;
			credit.scale.x = narrow;
			credit.x = centre - credit.width / 2;
			add(credit);
		}
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		// Timed by the game clock, so the bob carries on across screen changes.
		final time:Float = FlxG.game.ticks * 0.001;
		logo.offset.y = Math.sin(time * 3) * 6;
		for (i in 0...dancers.length)
			dancers[i].angle = Math.sin(time * 4 + i * Math.PI) * 2.5;
	}

	function set_status(value:String):String
	{
		if (label != null)
			label.text = value;
		return status = value;
	}

	function set_progress(value:Float):Float
	{
		progress = value;
		if (barFill != null)
		{
			barBack.visible = barFill.visible = value >= 0;
			barFill.clipRect = FlxRect.get(0, 0, barFill.frameWidth * FlxMath.bound(value, 0, 1), barFill.frameHeight);
		}
		return value;
	}
}
