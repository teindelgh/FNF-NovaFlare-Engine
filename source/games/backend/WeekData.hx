package games.backend;

import haxe.Json;

import openfl.utils.Assets as OpenFlAssets;

typedef WeekFile =
{
	// JSON variables
	var songs:Array<Dynamic>;
	var weekCharacters:Array<String>;
	var weekBackground:String;
	var weekBefore:String;
	var storyName:String;
	var weekName:String;
	var freeplayColor:Array<Int>;
	var startUnlocked:Bool;
	var hiddenUntilUnlocked:Bool;
	var hideStoryMode:Bool;
	var hideFreeplay:Bool;
	var difficulties:String;
}

class WeekData
{
	public static var weeksLoaded:Map<String, WeekData> = new Map<String, WeekData>();
	public static var weeksList:Array<String> = [];

	public var folder:String = '';

	// JSON variables
	public var songs:Array<Dynamic>;
	public var weekCharacters:Array<String>;
	public var weekBackground:String;
	public var weekBefore:String;
	public var storyName:String;
	public var weekName:String;
	public var freeplayColor:Array<Int>;
	public var startUnlocked:Bool;
	public var hiddenUntilUnlocked:Bool;
	public var hideStoryMode:Bool;
	public var hideFreeplay:Bool;
	public var difficulties:String;

	public var fileName:String;

	public var fullName:String;

	public static function createWeekFile():WeekFile
	{
		var weekFile:WeekFile = {
			songs: [
				["Bopeebo", "dad", [146, 113, 253]],
				["Fresh", "dad", [146, 113, 253]],
				["Dad Battle", "dad", [146, 113, 253]]
			],
			weekCharacters: ['dad', 'bf', 'gf'],
			weekBackground: 'stage',
			weekBefore: 'tutorial',
			storyName: 'Your New Week',
			weekName: 'Custom Week',
			freeplayColor: [146, 113, 253],
			startUnlocked: true,
			hiddenUntilUnlocked: false,
			hideStoryMode: false,
			hideFreeplay: false,
			difficulties: ''
		};
		return weekFile;
	}

	// HELP: Is there any way to convert a WeekFile to WeekData without having to put all variables there manually? I'm kind of a noob in haxe lmao
	public function new(weekFile:WeekFile, fileName:String)
	{
		// here ya go - MiguelItsOut
		for (field in Reflect.fields(weekFile))
			if (Reflect.fields(this).contains(field)) // Reflect.hasField() won't fucking work :/
				Reflect.setProperty(this, field, Reflect.getProperty(weekFile, field));

		this.fileName = fileName;
	}

	public static function reloadWeekFiles(isStoryMode:Null<Bool> = false)
	{
		weeksList = [];
		weeksLoaded.clear();
		
		var originPath:Array<String> = [Paths.getSharedPath()];
		#if MODS_ALLOWED
		var modPath:Array<String> = [Paths.mods()];
		for (mod in Mods.parseList().enabled)
			modPath.push(Paths.mods(mod + '/'));
		#end
		
		var txtList:Array<String> = CoolUtil.coolTextFile(Paths.getSharedPath('weeks/weekList.txt'));
		for (path in 0...originPath.length)
		{
			for (i in 0...txtList.length)
			{
				var weekJson:String = originPath[path] + 'weeks/' + txtList[i] + '.json';
				if (!weeksLoaded.exists('origin-' + txtList[i]))
				{
					var jsonFile:WeekFile = getFile(weekJson);
					if (jsonFile != null)
					{
						var weekFile:WeekData = new WeekData(jsonFile, txtList[i]);
						weekFile.fullName = 'origin-' + txtList[i];

						if (weekFile != null
							&& (isStoryMode == null
								|| (isStoryMode && !weekFile.hideStoryMode && !weekFile.hiddenUntilUnlocked)
								|| (!isStoryMode && !weekFile.hideFreeplay)))
						{
							weeksLoaded.set('origin-' + txtList[i], weekFile);
							weeksList.push('origin-' + txtList[i]);
						}
					}
				}
			}
		}

		#if MODS_ALLOWED
		for (i in 0...modPath.length)
		{
			var folderPath:String = modPath[i] + 'weeks/';
			if (FileSystem.exists(folderPath))
			{
				var listOfWeeks:Array<String> = CoolUtil.coolTextFile(folderPath + 'weekList.txt');
				for (daWeek in listOfWeeks)
				{
					var path:String = folderPath + daWeek + '.json';
					if (FileSystem.exists(path))
					{
						addWeek(daWeek, path, modPath[i], i);
					}
				}

				// Android lists files in no particular order.
				final files:Array<String> = FileSystem.readDirectory(folderPath);
				files.sort(naturalOrder);
				for (file in files)
				{
					var path = haxe.io.Path.join([folderPath, file]);
					if (!FileSystem.isDirectory(path) && file.endsWith('.json'))
					{
						addWeek(file.substr(0, file.length - 5), path, modPath[i], i);
					}
				}
			}
		}
		#end

		if (isStoryMode == true)
			tidyStoryOrder();
	}

	/** Sorts names so that "week2" comes before "week10". */
	static function naturalOrder(a:String, b:String):Int
	{
		final digits:EReg = ~/[0-9]+/g;
		final pad = function(found:EReg):String return StringTools.lpad(found.matched(0), '0', 8);
		return Reflect.compare(digits.map(a.toLowerCase(), pad), digits.map(b.toLowerCase(), pad));
	}

	/**
	 * Story Mode order: the base game first, then one mod after another, and
	 * inside a mod the full weeks before the single-song extras.
	 */
	static function tidyStoryOrder():Void
	{
		final ordered:Array<String> = [];
		final folders:Array<String> = [];
		final full:Map<String, Array<String>> = [];
		final single:Map<String, Array<String>> = [];

		for (name in weeksList)
		{
			if (StringTools.startsWith(name, 'origin-'))
			{
				ordered.push(name); // weekList.txt already has these in order
				continue;
			}

			final week:WeekData = weeksLoaded.get(name);
			if (!full.exists(week.folder))
			{
				folders.push(week.folder);
				full.set(week.folder, []);
				single.set(week.folder, []);
			}
			final group = (week.songs != null && week.songs.length > 1) ? full : single;
			group.get(week.folder).push(name);
		}

		for (folder in folders)
		{
			for (name in full.get(folder))
				ordered.push(name);
			for (name in single.get(folder))
				ordered.push(name);
		}
		weeksList = ordered;
	}

	/**
	 * Whether the week another week names in `weekBefore` has been beaten.
	 * Scores are saved under "origin-week1" or "modfolder-week1", while week
	 * files usually just say "week1".
	 */
	public static function isWeekBeaten(name:String, folder:String, beaten:Map<String, Bool>):Bool
	{
		for (key in [name, '$folder-$name', 'origin-$name'])
			if (beaten.get(key) == true)
				return true;
		return false;
	}

	private static function addWeek(weekName:String, filePath:String, modPath:String, i:Int)
	{
		var modName = modPath.substring(Paths.mods().length, modPath.length - 1);

		if (!weeksLoaded.exists(modName + '-' + weekName))
		{
			var week:WeekFile = getFile(filePath);
			if (week != null)
			{
				var weekFile:WeekData = new WeekData(week, weekName);
				weekFile.folder = modName;
				weekFile.fullName = modName + '-' + weekName;
				if ((PlayState.isStoryMode && !weekFile.hideStoryMode && !weekFile.hiddenUntilUnlocked) || (!PlayState.isStoryMode && !weekFile.hideFreeplay))
				{
					weeksLoaded.set(modName + '-' + weekName, weekFile);
					weeksList.push(modName + '-' + weekName);
				}
			}
		}
	}

	private static function getFile(path:String):WeekFile
	{
		var rawJson:String = null;
		#if MODS_ALLOWED
		if (FileSystem.exists(path))
		{
			rawJson = File.getContent(path);
		}
		#else
		if (OpenFlAssets.exists(path))
		{
			rawJson = OpenFlAssets.getText(path);
		}
		#end

		if (rawJson != null && rawJson.length > 0)
		{
			return cast tjson.TJSON.parse(rawJson);
		}
		return null;
	}

	//   FUNCTIONS YOU WILL PROBABLY NEVER NEED TO USE
	// To use on PlayState.hx or Highscore stuff
	public static function getWeekFileName():String
	{
		return weeksList[PlayState.storyWeek];
	}

	// Used on LoadingState, nothing really too relevant
	public static function getCurrentWeek():WeekData
	{
		return weeksLoaded.get(weeksList[PlayState.storyWeek]);
	}

	public static function setDirectoryFromWeek(?data:WeekData = null)
	{
		Mods.currentModDirectory = '';
		if (data != null && data.folder != null && data.folder.length > 0)
		{
			Mods.currentModDirectory = data.folder;
		}
	}
}
