package org.novaflare.display;

import android.app.Activity;
import android.os.Build;
import android.view.WindowManager;

import org.haxe.extension.Extension;

/** Lets the game draw into the camera cutout, where phones show the status icons. */
public final class CutoutMode {

	private static Integer originalMode;

	public static void setHidden(final boolean hidden) {
		final Activity activity = Extension.mainActivity;
		// Cutouts only exist in the Android API from version 9 (P).
		if (activity == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return;

		activity.runOnUiThread(new Runnable() {
			@Override
			public void run() {
				WindowManager.LayoutParams params = activity.getWindow().getAttributes();
				if (originalMode == null) originalMode = params.layoutInDisplayCutoutMode;
				params.layoutInDisplayCutoutMode = hidden
					? WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
					: originalMode;
				activity.getWindow().setAttributes(params);
			}
		});
	}
}
