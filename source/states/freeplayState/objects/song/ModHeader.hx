package states.freeplayState.objects.song;

/** Title bar above the first song of each mod in the Freeplay list. */
class ModHeader extends FlxSpriteGroup
{
	static public final fixWidth:Int = 440;
	static public final fixHeight:Int = #if mobile 32 #else 28 #end;
	/** Height reserved in the list for one header. */
	static public final space:Int = fixHeight + 8;

	public final folder:String;

	/** Id of the first shown song of this mod, or -1 while none is shown. */
	public var firstSong:Int = -1;

	var nameText:FlxText;
	var countText:FlxText;

	public function new(folder:String, modName:String, color:FlxColor)
	{
		super();
		this.folder = folder;

		var panel = new SkewRoundRect(0, 0, fixWidth, fixHeight, fixHeight / 2, fixHeight / 2, -10, 0, FlxColor.BLACK, 0.65);
		add(panel);

		var accent = new SkewRoundRect(8, 5, 8, fixHeight - 10, 6, 6, -10, 0, color);
		add(accent);

		nameText = new FlxText(26, 0, 0, modName, Std.int(fixHeight * 0.55));
		nameText.setFormat(Paths.font(Language.get('fontName', 'main') + '.ttf'), Std.int(fixHeight * 0.55), FlxColor.WHITE, LEFT);
		nameText.borderStyle = NONE;
		nameText.antialiasing = ClientPrefs.data.antialiasing;
		// Long mod names are narrowed so the song count stays on screen.
		var maxWidth:Float = fixWidth - 150;
		if (nameText.width > maxWidth)
		{
			nameText.scale.x = maxWidth / nameText.width;
			nameText.updateHitbox();
		}
		nameText.y = (fixHeight - nameText.height) / 2;
		add(nameText);

		countText = new FlxText(0, 0, 0, '0', Std.int(fixHeight * 0.45));
		countText.setFormat(Paths.font(Language.get('fontName', 'main') + '.ttf'), Std.int(fixHeight * 0.45), FlxColor.WHITE, LEFT);
		countText.borderStyle = NONE;
		countText.antialiasing = ClientPrefs.data.antialiasing;
		countText.alpha = 0.55;
		countText.x = nameText.x + nameText.width + 12;
		countText.y = (fixHeight - countText.height) / 2;
		add(countText);
	}

	public function setCount(count:Int):Void
	{
		countText.text = Language.getPhrase('groupSongCount', '{1} songs', [count]);
	}

	/**
	 * Places the header above its first row, following the same curve as the
	 * song rows. Off screen headers are hidden.
	 */
	public function follow(rowY:Float):Void
	{
		var top:Float = rowY - space + 4;
		var onScreen:Bool = top + fixHeight > 0 && top < FlxG.height;
		if (visible != onScreen) visible = onScreen;
		if (!onScreen) return;

		var curve:Float = Math.pow(Math.abs(top + fixHeight / 2 - FlxG.height / 2) / (FlxG.height / 2) * 10, 1.8);
		setPosition(FlxG.width - SongRect.fixWidth + 86 + curve, top);
	}
}
