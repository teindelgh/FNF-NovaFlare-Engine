package games.backend;

import general.backend.ClientPrefs;

/**
 * Hit windows and accuracy weights for the Timing Preset option.
 * Every time here is in real milliseconds either side of a note.
 */
class TimingRules
{
	public static inline final DEFAULT:String = 'Default';
	public static inline final LAZER:String = 'osu!mania lazer';
	public static inline final STANDARD:String = 'osu!mania standard';
	public static inline final FUNKY:String = 'Funky Friday';
	public static final PRESETS:Array<String> = [DEFAULT, LAZER, STANDARD, FUNKY];

	/** Rules of the current song. Set whenever a song or an editor playtest starts. */
	public static var active(get, set):TimingRules;

	static var _active:TimingRules;

	public var preset:String = DEFAULT;
	public var od:Int = 8;

	public var marvelous:Bool = true; // is there a Marvelous judgement
	public var marvelousWindow:Float = 15;
	public var sickWindow:Float = 45;
	public var goodWindow:Float = 90;
	public var badWindow:Float = 135;
	// Anything hit outside badWindow but inside these is the lowest judgement.
	public var earlyZone:Float = 0;
	public var lateZone:Float = 0;
	/** A press earlier than earlyZone but inside this is a miss, like osu!. 0 is off. */
	public var missZone:Float = 0;

	public var marvelousMod:Float = 1;
	public var sickMod:Float = 1;
	public var goodMod:Float = 0.75;
	public var badMod:Float = 0.5;
	public var shitMod:Float = 0;

	public function new() {}

	static function get_active():TimingRules
	{
		if (_active == null)
			_active = fromSettings();
		return _active;
	}

	static function set_active(value:TimingRules):TimingRules
		return _active = value;

	public static function fromSettings():TimingRules
		return fromPreset(ClientPrefs.data.timingPreset, ClientPrefs.data.osuOD);

	/** Rules a replay or saved result was played with. Old records have none, so Default. */
	public static function fromRecord(record:Dynamic):TimingRules
	{
		var preset:String = record == null ? null : record.timingPreset;
		var od:Null<Int> = record == null ? null : record.osuOD;
		return fromPreset(preset == null ? DEFAULT : preset, od == null ? 8 : od);
	}

	/** Default (and unknown names) use the player's own window settings. */
	public static function fromPreset(preset:String, od:Int):TimingRules
	{
		var rules = new TimingRules();
		rules.od = od < 0 ? 0 : (od > 10 ? 10 : od);

		switch (preset)
		{
			case LAZER:
				rules.preset = LAZER;
				rules.marvelous = true;
				rules.marvelousWindow = lazerWindow(rules.od, 22.4, 19.4, 13.9);
				rules.sickWindow = lazerWindow(rules.od, 64, 49, 34);
				rules.goodWindow = lazerWindow(rules.od, 97, 82, 67);
				rules.badWindow = lazerWindow(rules.od, 127, 112, 97);
				rules.earlyZone = rules.lateZone = lazerWindow(rules.od, 151, 136, 121);
				rules.missZone = lazerWindow(rules.od, 188, 173, 158);
				rules.sickMod = 300 / 305;
				rules.goodMod = 200 / 305;
				rules.badMod = 100 / 305;
				rules.shitMod = 50 / 305;

			case STANDARD:
				rules.preset = STANDARD;
				rules.marvelous = true;
				rules.marvelousWindow = 16.5;
				rules.sickWindow = 64 - 3 * rules.od + 0.5;
				rules.goodWindow = 97 - 3 * rules.od + 0.5;
				rules.badWindow = 127 - 3 * rules.od + 0.5;
				rules.earlyZone = 151 - 3 * rules.od + 0.5;
				// osu!stable has no late 50: an unhit note is lost after the 100 window.
				rules.lateZone = rules.badWindow;
				rules.missZone = 188 - 3 * rules.od + 0.5;
				rules.sickMod = 1;
				rules.goodMod = 2 / 3;
				rules.badMod = 1 / 3;
				rules.shitMod = 1 / 6;

			case FUNKY:
				// Windows as reported by the player. Accuracy weights are NovaFlare's own.
				rules.preset = FUNKY;
				rules.marvelous = false;
				rules.marvelousWindow = 0;
				rules.sickWindow = 50;
				rules.goodWindow = 100;
				rules.badWindow = 150; // shown as Ok
				rules.earlyZone = rules.lateZone = 200; // up to here is Funky Friday's Bad

			default:
				rules.preset = DEFAULT;
				rules.marvelous = ClientPrefs.data.marvelousRating;
				rules.marvelousWindow = ClientPrefs.data.marvelousWindow;
				rules.sickWindow = ClientPrefs.data.sickWindow;
				rules.goodWindow = ClientPrefs.data.goodWindow;
				rules.badWindow = ClientPrefs.data.badWindow;
				rules.earlyZone = rules.lateZone = (ClientPrefs.data.safeFrames / 60) * 1000;
		}

		return rules;
	}

	// Same maths as osu!lazer's ManiaHitWindows.
	static function lazerWindow(od:Int, od0:Float, od5:Float, od10:Float):Float
	{
		var value:Float = od5;
		if (od > 5)
			value = od5 + (od10 - od5) * ((od - 5) / 5);
		else if (od < 5)
			value = od5 + (od5 - od0) * ((od - 5) / 5);
		return Math.ffloor(value) + 0.5;
	}

	/** The widest hit window. */
	public var zone(get, never):Float;

	function get_zone():Float
		return Math.max(earlyZone, lateZone);

	/** Stored as the timing of a missed note. Always outside every hit window. */
	public var missMarker(get, never):Float;

	function get_missMarker():Float
		return Math.max(167, Math.ffloor(zone) + 1);

	/** 0 marvelous, 1 sick, 2 good, 3 bad, 4 shit, 5 miss. */
	public function classify(ms:Float):Int
	{
		var diff:Float = Math.abs(ms);
		if (marvelous && diff <= marvelousWindow)
			return 0;
		if (diff <= sickWindow)
			return 1;
		if (diff <= goodWindow)
			return 2;
		if (diff <= badWindow)
			return 3;
		if (diff <= zone)
			return 4;
		return 5;
	}

	/** Name shown for the two judgements Funky Friday calls something else. */
	public function label(rating:String):String
	{
		return switch (rating)
		{
			case 'bad': preset == FUNKY ? 'Ok' : 'Bad';
			case 'shit': preset == FUNKY ? 'Bad' : 'Shit';
			default: rating.charAt(0).toUpperCase() + rating.substr(1);
		}
	}

	public function shortName():String
	{
		return switch (preset)
		{
			case LAZER: 'osu! lazer OD' + od;
			case STANDARD: 'osu! std OD' + od;
			default: preset;
		}
	}
}
