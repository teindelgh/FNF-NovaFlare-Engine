package games.backend;

class Rating
{
	public var name:String = '';
	public var image:String = '';
	public var hitWindow:Null<Float> = 0; // ms
	public var ratingMod:Float = 1;
	public var score:Int = 350;
	public var noteSplash:Bool = true;
	public var hits:Int = 0;
	public var color:Int = 0xFFFFFFFF;

	public function new(name:String)
	{
		this.name = name;
		this.image = name;
		this.hitWindow = 0;

		var window:String = name + 'Window';
		try
		{
			this.hitWindow = Reflect.field(ClientPrefs.data, window);
		}
		catch (e)
			FlxG.log.error(e);
	}

	public static function loadDefault(?rules:TimingRules):Array<Rating>
	{
		if (rules == null)
			rules = TimingRules.fromSettings();

		var ratingsData:Array<Rating> = [new Rating('sick')]; // highest rating goes first

		var rating:Rating = new Rating('good');
		rating.score = 200;
		rating.noteSplash = false;
		ratingsData.push(rating);

		var rating:Rating = new Rating('bad');
		rating.score = 100;
		rating.noteSplash = false;
		ratingsData.push(rating);

		var rating:Rating = new Rating('shit');
		rating.score = 50;
		rating.noteSplash = false;
		ratingsData.push(rating);

		if (rules.marvelous)
		{
			var rating:Rating = new Rating('marvelous');
			rating.score = 500;
			rating.image = ClientPrefs.data.marvelousSprite ? 'marvelous' : 'sick';
			rating.noteSplash = true;
			ratingsData.push(rating);
		}

		var windows:Array<Float> = [rules.sickWindow, rules.goodWindow, rules.badWindow, rules.zone];
		var mods:Array<Float> = [rules.sickMod, rules.goodMod, rules.badMod, rules.shitMod];
		for (i in 0...4)
		{
			ratingsData[i].hitWindow = windows[i];
			ratingsData[i].ratingMod = mods[i];
		}
		if (rules.marvelous)
		{
			ratingsData[4].hitWindow = rules.marvelousWindow;
			ratingsData[4].ratingMod = rules.marvelousMod;
		}
		return ratingsData;
	}
}
