package mobile.backend;

/** The "Hide Black Notch" option. Does nothing outside Android. */
class DisplayNotch
{
	#if android
	static var setHidden:Bool->Void;
	#end

	public static function apply():Void
	{
		#if android
		if (setHidden == null)
		{
			setHidden = lime.system.JNI.createStaticMethod('org/novaflare/display/CutoutMode', 'setHidden', '(Z)V', false, true);
			if (setHidden == null)
			{
				trace('Hide Black Notch is unavailable in this build.');
				return;
			}
		}
		setHidden(ClientPrefs.data.hideNotch);
		#end
	}
}
