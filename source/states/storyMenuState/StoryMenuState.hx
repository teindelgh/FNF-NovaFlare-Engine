package states.storyMenuState;

import openfl.utils.Assets;
import openfl.utils.AssetType;

import flixel.group.FlxGroup;
import flixel.graphics.FlxGraphic;

import general.objects.MenuItem;
import general.objects.MenuCharacter;

import substates.GameplayChangersSubstate;
import substates.ResetScoreSubState;

import games.backend.WeekData;
import games.backend.Highscore;
import games.backend.Song;

import states.mainMenuState.MainMenuState;
import states.freeplayState.FreeplayState;

class StoryMenuState extends MusicBeatState
{
	public static var weekCompleted:Map<String, Bool> = new Map<String, Bool>();

	var scoreText:FlxText;

	private static var lastDifficultyName:String = '';

	var curDifficulty:Int = 1;

	var txtWeekTitle:FlxText;
	var bgSprite:FlxSprite;

	private static var curWeek:Int = 0;

	var txtTracklist:FlxText;
	var txtWeekSource:FlxText;

	static inline final PANEL_WIDTH:Int = 278;

	var grpWeekText:FlxTypedGroup<MenuItem>;
	var grpWeekCharacters:FlxTypedGroup<MenuCharacter>;

	var grpLocks:FlxTypedGroup<FlxSprite>;

	var difficultySelectors:FlxGroup;
	var sprDifficulty:FlxSprite;
	var leftArrow:FlxSprite;
	var rightArrow:FlxSprite;

	var loadedWeeks:Array<WeekData> = [];

	override function create()
	{
		Paths.clearSongAudioCache();
		Paths.clearStoredMemory();
		Paths.clearUnusedMemory();

		Song.forceEngineVersion = null;

		PlayState.isStoryMode = true;
		WeekData.reloadWeekFiles(true);
		if (curWeek >= WeekData.weeksList.length)
			curWeek = 0;
		persistentUpdate = persistentDraw = true;

		scoreText = new FlxText(FlxG.width * 0.5, 5, 1280, "WEEK SCORE:" + displayedScore, 36);
		scoreText.setFormat(Assets.getFont("assets/fonts/montserrat.ttf").fontName, 32);
		scoreText.alignment = CENTER;
		scoreText.screenCenter(X);
		scoreText.antialiasing = ClientPrefs.data.antialiasing;

		txtWeekTitle = new FlxText(FlxG.width * 0.5, 50, 1280, "", 32);
		txtWeekTitle.setFormat(Assets.getFont("assets/fonts/montserrat.ttf").fontName, 20);
		txtWeekTitle.alignment = CENTER;
		txtWeekTitle.screenCenter(X);
		txtWeekTitle.antialiasing = ClientPrefs.data.antialiasing;
		// txtWeekTitle.alpha = 0.7;

		var rankText:FlxText = new FlxText(0, 10);
		rankText.text = 'RANK: GREAT';
		rankText.setFormat(Assets.getFont("assets/fonts/montserrat.ttf").fontName, 32);
		rankText.size = scoreText.size;
		rankText.screenCenter(X);
		rankText.antialiasing = ClientPrefs.data.antialiasing;

		var ui_tex = Paths.getSparrowAtlas('campaign_menu_UI_assets');
		var bgYellow:FlxSprite = new FlxSprite(0, 56).makeGraphic(FlxG.width, 386, 0xFFF9CF51);

		bgSprite = new FlxSprite(0, 56);

		grpWeekText = new FlxTypedGroup<MenuItem>();
		add(grpWeekText);

		var blackBarThingie:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, 56, FlxColor.BLACK);
		add(blackBarThingie);

		grpWeekCharacters = new FlxTypedGroup<MenuCharacter>();

		grpLocks = new FlxTypedGroup<FlxSprite>();
		add(grpLocks);

		#if DISCORD_ALLOWED
		// Updating Discord Rich Presence
		DiscordClient.changePresence("In the Menus", null);
		#end

		var num:Int = 0;
		for (i in 0...WeekData.weeksList.length)
		{
			var weekFile:WeekData = WeekData.weeksLoaded.get(WeekData.weeksList[i]);
			var isLocked:Bool = weekIsLocked(WeekData.weeksList[i]);
			if (!isLocked || !weekFile.hiddenUntilUnlocked)
			{
				loadedWeeks.push(weekFile);
				WeekData.setDirectoryFromWeek(weekFile);
				var weekThing:MenuItem = new MenuItem(0, bgSprite.y + 396, weekFile.fileName, weekFile.weekName);
				weekThing.fitInside(380, 110);
				weekThing.y += ((weekThing.height + 20) * num);
				weekThing.targetY = num;
				grpWeekText.add(weekThing);

				weekThing.screenCenter(X);
				// weekThing.updateHitbox();

				// Needs an offset thingie
				if (isLocked)
				{
					var lock:FlxSprite = new FlxSprite(weekThing.width + 10 + weekThing.x);
					lock.antialiasing = ClientPrefs.data.antialiasing;
					lock.frames = ui_tex;
					lock.animation.addByPrefix('lock', 'lock');
					lock.animation.play('lock');
					lock.ID = num; // its week's place in grpWeekText
					grpLocks.add(lock);
				}
				num++;
			}
		}

		WeekData.setDirectoryFromWeek(loadedWeeks[0]);
		var charArray:Array<String> = portraitNames(loadedWeeks[0].weekCharacters);
		for (char in 0...3)
		{
			var weekCharacterThing:MenuCharacter = new MenuCharacter((FlxG.width * 0.25) * (1 + char) - 260, charArray[char]);
			weekCharacterThing.y += 70;
			grpWeekCharacters.add(weekCharacterThing);
		}

		difficultySelectors = new FlxGroup();
		add(difficultySelectors);

		// Anchored to the right edge: placing them after the first week's picture
		// pushed the right arrow off the screen when that picture was wide.
		leftArrow = new FlxSprite(FlxG.width - 440, bgSprite.y + 420);
		leftArrow.antialiasing = ClientPrefs.data.antialiasing;
		leftArrow.frames = ui_tex;
		leftArrow.animation.addByPrefix('idle', "arrow left");
		leftArrow.animation.addByPrefix('press', "arrow push left");
		leftArrow.animation.play('idle');
		difficultySelectors.add(leftArrow);

		Difficulty.resetList();
		if (lastDifficultyName == '')
		{
			lastDifficultyName = Difficulty.getDefault();
		}
		curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(lastDifficultyName)));

		sprDifficulty = new FlxSprite(0, leftArrow.y);
		sprDifficulty.antialiasing = ClientPrefs.data.antialiasing;
		difficultySelectors.add(sprDifficulty);

		rightArrow = new FlxSprite(leftArrow.x + 376, leftArrow.y);
		rightArrow.antialiasing = ClientPrefs.data.antialiasing;
		rightArrow.frames = ui_tex;
		rightArrow.animation.addByPrefix('idle', 'arrow right');
		rightArrow.animation.addByPrefix('press', "arrow push right", 24, false);
		rightArrow.animation.play('idle');
		difficultySelectors.add(rightArrow);

		add(bgYellow);

		add(bgSprite);

		add(grpWeekCharacters);

		// The song list has its own panel, clear of the touch D-pad.
		final panelX:Float = FlxG.width - PANEL_WIDTH - 12;
		var panel:FlxSprite = new FlxSprite(panelX, 68).makeGraphic(PANEL_WIDTH, 362, 0xC0000000);
		add(panel);

		var tracksSprite:FlxSprite = new FlxSprite(0, 80).loadGraphic(Paths.image('Menu_Tracks'));
		tracksSprite.antialiasing = ClientPrefs.data.antialiasing;
		tracksSprite.x = panelX + (PANEL_WIDTH - tracksSprite.width) / 2;
		add(tracksSprite);

		txtTracklist = new FlxText(panelX + 9, 132, PANEL_WIDTH - 18, "", 28);
		txtTracklist.alignment = CENTER;
		txtTracklist.font = rankText.font;
		txtTracklist.color = 0xFFe55777;
		txtTracklist.antialiasing = ClientPrefs.data.antialiasing;
		add(txtTracklist);

		// Which mod the week comes from, and where you are in the list.
		txtWeekSource = new FlxText(panelX + 9, 380, PANEL_WIDTH - 18, "", 16);
		txtWeekSource.alignment = CENTER;
		txtWeekSource.font = rankText.font;
		txtWeekSource.antialiasing = ClientPrefs.data.antialiasing;
		add(txtWeekSource);
		// add(rankText);
		add(scoreText);
		add(txtWeekTitle);

		changeWeek();
		changeDifficulty();

		addVirtualPad(LEFT_FULL, A_B_X_Y);

		super.create();
	}

	override function closeSubState()
	{
		persistentUpdate = true;
		changeWeek();
		super.closeSubState();
		removeVirtualPad();
		addVirtualPad(LEFT_FULL, A_B_X_Y);
	}

	override function update(elapsed:Float)
	{
		if (lerpScore != intendedScore)
		{
			lerpScore = FlxMath.lerp(intendedScore, lerpScore, Math.exp(-elapsed * 30));
			if (Math.abs(intendedScore - lerpScore) < 10)
				lerpScore = intendedScore;

			final score = Math.floor(lerpScore);
			if (score != displayedScore)
			{
				displayedScore = score;
				scoreText.text = "WEEK SCORE:" + displayedScore;
			}
		}

		if (!movedBack && !selectedWeek)
		{
			var upP = controls.UI_UP_P;
			var downP = controls.UI_DOWN_P;
			if (upP)
			{
				changeWeek(-1);
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}

			if (downP)
			{
				changeWeek(1);
				FlxG.sound.play(Paths.sound('scrollMenu'));
			}

			if (FlxG.mouse.wheel != 0)
			{
				FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
				changeWeek(-FlxG.mouse.wheel);
				changeDifficulty();
			}

			if (controls.UI_RIGHT)
				rightArrow.animation.play('press')
			else
				rightArrow.animation.play('idle');

			if (controls.UI_LEFT)
				leftArrow.animation.play('press');
			else
				leftArrow.animation.play('idle');

			if (controls.UI_RIGHT_P)
				changeDifficulty(1);
			else if (controls.UI_LEFT_P)
				changeDifficulty(-1);
			else if (upP || downP)
				changeDifficulty();

			if (FlxG.keys.justPressed.CONTROL || virtualPad.buttonX.justPressed)
			{
				persistentUpdate = false;
				openSubState(new GameplayChangersSubstate());
				removeVirtualPad();
			}
			else if (controls.RESET || virtualPad.buttonY.justPressed)
			{
				persistentUpdate = false;
				openSubState(new ResetScoreSubState('', curDifficulty, '', curWeek));
				removeVirtualPad();
				// FlxG.sound.play(Paths.sound('scrollMenu'));
			}
			else if (controls.ACCEPT)
			{
				selectWeek();
			}
		}

		if (controls.BACK && !movedBack && !selectedWeek)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			movedBack = true;
			MusicBeatState.switchState(new MainMenuState());
		}

		super.update(elapsed);

		grpLocks.forEach(function(lock:FlxSprite)
		{
			lock.y = grpWeekText.members[lock.ID].y;
			lock.visible = (lock.y > FlxG.height / 2);
		});
	}

	var movedBack:Bool = false;
	var selectedWeek:Bool = false;
	var stopspamming:Bool = false;

	function selectWeek()
	{
		if (!weekIsLocked(loadedWeeks[curWeek].fullName))
		{
			// We can't use Dynamic Array .copy() because that crashes HTML5, here's a workaround.
			var songArray:Array<String> = [];
			var leWeek:Array<Dynamic> = loadedWeeks[curWeek].songs;
			for (i in 0...leWeek.length)
			{
				songArray.push(leWeek[i][0]);
			}

			// Nevermind that's stupid lmao
			try
			{
				PlayState.storyPlaylist = songArray;
				PlayState.isStoryMode = true;
				selectedWeek = true;

				var diffic = Difficulty.getFilePath(curDifficulty);
				if (diffic == null)
					diffic = '';

				PlayState.storyDifficulty = curDifficulty;

				PlayState.SONG = Song.loadFromJson(PlayState.storyPlaylist[0].toLowerCase() + diffic, PlayState.storyPlaylist[0].toLowerCase());
				PlayState.campaignScore = 0;
				PlayState.campaignMisses = 0;
			}
			catch (e:Dynamic)
			{
				trace('ERROR! $e');
				selectedWeek = false;
				FlxG.sound.play(Paths.sound('cancelMenu'));
				return;
			}

			if (stopspamming == false)
			{
				FlxG.sound.play(Paths.sound('confirmMenu'));

				grpWeekText.members[curWeek].isFlashing = true;
				for (char in grpWeekCharacters.members)
				{
					if (char.character != '' && char.hasConfirmAnimation)
					{
						char.animation.play('confirm');
					}
				}
				stopspamming = true;
			}

			LoadingState.prepareToSong();
			new FlxTimer().start(1, function(tmr:FlxTimer)
			{
				LoadingState.prepareToSong();
				if (ClientPrefs.data.loadingScreen)
				{
					FlxTransitionableState.skipNextTransIn = true;
					FlxTransitionableState.skipNextTransOut = true;
				}
				LoadingState.loadAndSwitchState(new PlayState(), true);
				FreeplayState.destroyFreeplayVocals();
			});

			#if (MODS_ALLOWED && DISCORD_ALLOWED)
			DiscordClient.loadModRPC();
			#end
		}
		else
			FlxG.sound.play(Paths.sound('cancelMenu'));
	}

	var tweenDifficulty:FlxTween;

	function changeDifficulty(change:Int = 0):Void
	{
		curDifficulty += change;

		if (curDifficulty < 0)
			curDifficulty = Difficulty.list.length - 1;
		if (curDifficulty >= Difficulty.list.length)
			curDifficulty = 0;

		WeekData.setDirectoryFromWeek(loadedWeeks[curWeek]);

		var diff:String = Difficulty.getString(curDifficulty);
		var newImage:FlxGraphic = Paths.image('menudifficulties/' + Paths.formatToSongPath(diff));
		if (newImage == null) // no picture for this difficulty: write its name
			newImage = general.backend.TextGraphic.make(diff, 48, 300);
		// trace(Mods.currentModDirectory + ', menudifficulties/' + Paths.formatToSongPath(diff));

		if (sprDifficulty.graphic != newImage)
		{
			sprDifficulty.loadGraphic(newImage);
			// Shrink to fit and centre between the two arrows.
			final room:Float = rightArrow.x - leftArrow.x - leftArrow.width - 8;
			final shrink:Float = Math.min(1, Math.min(room / sprDifficulty.frameWidth, 90 / sprDifficulty.frameHeight));
			sprDifficulty.scale.set(shrink, shrink);
			sprDifficulty.updateHitbox();
			sprDifficulty.x = (leftArrow.x + leftArrow.width + rightArrow.x - sprDifficulty.width) / 2;
			sprDifficulty.alpha = 0;
			sprDifficulty.y = leftArrow.y - 15;

			if (tweenDifficulty != null)
				tweenDifficulty.cancel();
			tweenDifficulty = FlxTween.tween(sprDifficulty, {y: leftArrow.y + 15, alpha: 1}, 0.07, {
				onComplete: function(twn:FlxTween)
				{
					tweenDifficulty = null;
				}
			});
		}
		lastDifficultyName = diff;

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fullName, curDifficulty);
		#end
	}

	var lerpScore:Float = 0;
	var displayedScore:Int = 0;
	var intendedScore:Int = 0;

	function changeWeek(change:Int = 0):Void
	{
		curWeek += change;

		if (curWeek >= loadedWeeks.length)
			curWeek = 0;
		if (curWeek < 0)
			curWeek = loadedWeeks.length - 1;

		var leWeek:WeekData = loadedWeeks[curWeek];
		WeekData.setDirectoryFromWeek(leWeek);

		var leName:String = leWeek.storyName;
		txtWeekTitle.text = leName.toUpperCase();
		txtWeekTitle.x = FlxG.width - (txtWeekTitle.width + 10);

		var bullShit:Int = 0;

		var unlocked:Bool = !weekIsLocked(leWeek.fullName);
		for (item in grpWeekText.members)
		{
			item.targetY = bullShit - curWeek;
			if (item.targetY == Std.int(0) && unlocked)
				item.alpha = 1;
			else
				item.alpha = 0.6;
			bullShit++;
		}

		bgSprite.visible = true;
		var assetName:String = leWeek.weekBackground;
		if (assetName == null || assetName.length < 1)
		{
			bgSprite.visible = false;
		}
		else
		{
			final art:FlxGraphic = Paths.image('menubackgrounds/menu_' + assetName);
			if (art == null)
				bgSprite.visible = false;
			else
			{
				bgSprite.loadGraphic(art);
				bgSprite.scale.set(1, 1);
				if (bgSprite.frameWidth > FlxG.width || bgSprite.frameHeight > 386)
					bgSprite.scale.set(FlxG.width / bgSprite.frameWidth, 386 / bgSprite.frameHeight);
				bgSprite.updateHitbox();
			}
		}
		PlayState.storyWeek = curWeek;

		Difficulty.loadFromWeek();
		difficultySelectors.visible = unlocked;

		if (Difficulty.list.contains(Difficulty.getDefault()))
			curDifficulty = Math.round(Math.max(0, Difficulty.defaultList.indexOf(Difficulty.getDefault())));
		else
			curDifficulty = 0;

		var newPos:Int = Difficulty.list.indexOf(lastDifficultyName);
		// trace('Pos of ' + lastDifficultyName + ' is ' + newPos);
		if (newPos > -1)
		{
			curDifficulty = newPos;
		}
		updateText();
	}

	function weekIsLocked(name:String):Bool
	{
		var leWeek:WeekData = WeekData.weeksLoaded.get(name);
		return (!leWeek.startUnlocked
			&& leWeek.weekBefore.length > 0
			&& !WeekData.isWeekBeaten(leWeek.weekBefore, leWeek.folder, weekCompleted));
	}

	/**
	 * The portrait to show, or none. A week naming a portrait that does not
	 * exist used to get a second Boyfriend in its place.
	 */
	/** The middle slot is Boyfriend; a side slot repeating it (a week left on defaults) stays empty. */
	function portraitNames(names:Array<String>):Array<String>
	{
		final shown:Array<String> = [for (name in names) portraitName(name)];
		for (side in [0, 2])
			if (shown[side] == shown[1])
				shown[side] = '';
		return shown;
	}

	function portraitName(name:String):String
	{
		if (name == null || name.length == 0)
			return '';
		return Paths.fileExists('images/menucharacters/$name.json', TEXT) ? name : '';
	}

	/** The mod a week belongs to, as written in its pack.json. */
	function sourceName(week:WeekData):String
	{
		if (StringTools.startsWith(week.fullName, 'origin-'))
			return "Friday Night Funkin'";
		if (week.folder == null || week.folder.length == 0 || week.folder == '/')
			return 'Mods';
		final pack:Dynamic = Mods.getPack(week.folder);
		final name:String = (pack != null && pack.name != null) ? Std.string(pack.name) : week.folder;
		return name.length > 26 ? name.substr(0, 24) + '...' : name;
	}

	function updateText()
	{
		var weekArray:Array<String> = loadedWeeks[curWeek].weekCharacters;
		for (i in 0...grpWeekCharacters.length)
		{
			grpWeekCharacters.members[i].changeCharacter(portraitNames(weekArray)[i]);
		}

		var leWeek:WeekData = loadedWeeks[curWeek];
		final trackList = new StringBuf();
		for (song in leWeek.songs)
		{
			trackList.add(song[0]);
			trackList.add('\n');
		}
		// Long weeks and long names get smaller letters to stay in the panel.
		txtTracklist.size = 28;
		txtTracklist.text = StringTools.rtrim(trackList.toString()).toUpperCase();
		while (txtTracklist.height > 240 && txtTracklist.size > 12)
			txtTracklist.size -= 2;

		txtWeekSource.text = sourceName(leWeek) + '\n' + (curWeek + 1) + ' / ' + loadedWeeks.length;

		#if !switch
		intendedScore = Highscore.getWeekScore(loadedWeeks[curWeek].fullName, curDifficulty);
		#end
	}
}
