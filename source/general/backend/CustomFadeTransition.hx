package general.backend;

import flixel.FlxSubState;

/** Fades between screens through the loading screen. */
class CustomFadeTransition extends FlxSubState
{
	public static var finishCallback:Void->Void;

	public static var nextCamera:FlxCamera;

	var isTransIn:Bool = false;
	var duration:Float;

	public function new(duration:Float, isTransIn:Bool)
	{
		this.isTransIn = isTransIn;
		this.duration = duration;

		super();
	}

	override function create()
	{
		var cam:FlxCamera = new FlxCamera();
		cam.bgColor = 0x00;
		FlxG.cameras.add(cam, false);

		cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		final move:Bool = ClientPrefs.data.customFade == 'Move';
		var screen:FunkyLoadingScreen = new FunkyLoadingScreen(ClientPrefs.data.customFadeText ? 'Loading game..' : '');
		add(screen);

		try
		{
			final sound:String = 'loading_' + (isTransIn ? 'open' : 'close') + (move ? '_move' : '_alpha');
			FlxG.sound.play(Paths.sound(sound), ClientPrefs.data.customFadeSound);
		}

		final done = function(_:FlxTween)
		{
			if (isTransIn)
				close();
			else if (finishCallback != null)
				finishCallback();
		};

		if (move)
		{
			screen.x = isTransIn ? 0 : -FlxG.width;
			FlxTween.tween(screen, {x: isTransIn ? FlxG.width : 0}, duration, {ease: FlxEase.expoInOut, onComplete: done});
		}
		else
		{
			screen.alpha = isTransIn ? 1 : 0;
			FlxTween.tween(screen, {alpha: isTransIn ? 0 : 1}, duration, {ease: FlxEase.sineInOut, onComplete: done});
		}

		super.create();
	}
}
