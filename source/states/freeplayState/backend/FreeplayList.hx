package states.freeplayState.backend;

/**
 * Text and list-layout rules for Freeplay. Plain logic only, no game objects.
 * Anything returned here is for display: charts, scores and replays must keep
 * using the original song, difficulty and folder names.
 */
class FreeplayList
{
	/** True for an empty field or the "N/A" fallback of a week file. */
	public static function isMissing(value:String):Bool
	{
		if (value == null)
			return true;
		var trimmed:String = StringTools.trim(value);
		return trimmed == '' || trimmed.toUpperCase() == 'N/A';
	}

	/**
	 * Gives an all lower case text a capital first letter. Text that already has
	 * a capital anywhere was styled on purpose and is returned unchanged.
	 */
	public static function sentenceCase(value:String):String
	{
		if (value == null)
			return '';
		if (value != value.toLowerCase())
			return value;

		for (i in 0...value.length)
		{
			var char:String = value.charAt(i);
			var upper:String = char.toUpperCase();
			if (upper != char)
				return value.substr(0, i) + upper + value.substr(i + 1);
			// A leading number ("2hot") stays as it is.
			var code:Int = value.charCodeAt(i);
			if (code >= '0'.code && code <= '9'.code)
				break;
		}
		return value;
	}

	/**
	 * Returns the song indices ordered by mod name. Songs of one folder stay
	 * together and keep their original (week) order, even when two folders share
	 * a mod name.
	 */
	public static function groupOrder(modNames:Array<String>, folders:Array<String>):Array<Int>
	{
		var order:Array<Int> = [for (i in 0...folders.length) i];
		order.sort(function(a:Int, b:Int):Int
		{
			var result:Int = compare(modNames[a].toLowerCase(), modNames[b].toLowerCase());
			if (result == 0)
				result = compare(folders[a], folders[b]);
			return result != 0 ? result : a - b;
		});
		return order;
	}

	static function compare(a:String, b:String):Int
	{
		return a == b ? 0 : (a < b ? -1 : 1);
	}

	/**
	 * Vertical position of every row, leaving room for a header above the first
	 * shown song of each folder. A hidden row takes the position of the next
	 * shown one.
	 */
	public static function rowOffsets(folders:Array<String>, shown:Array<Bool>, rowSpacing:Float, headerSpace:Float):Array<Float>
	{
		var offsets:Array<Float> = [];
		var y:Float = 0;
		var lastFolder:String = null;
		for (i in 0...folders.length)
		{
			if (shown[i] && folders[i] != lastFolder)
			{
				lastFolder = folders[i];
				y += headerSpace;
			}
			offsets.push(y);
			if (shown[i])
				y += rowSpacing;
		}
		return offsets;
	}
}
