package com.godot.game;

import android.app.Activity;
import android.os.Handler;
import android.os.Looper;
import android.os.SystemClock;
import android.util.Log;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.FrameLayout;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import com.huawei.hms.ads.*;
import com.huawei.hms.ads.banner.BannerView;

public final class BloomvitoAds extends GodotPlugin {
    private static final String TAG = "BloomvitoAds";
    private static final String BANNER_ID = "d0f85c8njj";
    private static final String FULL_ID = "d8mxuxcew0";
    private final Handler ui = new Handler(Looper.getMainLooper());
    private BannerView banner;
    private InterstitialAd full;
    private boolean playing, foreground = true, destroyed, initialized, showing, bannerLoaded;
    private int wins;
    private long lastFull = SystemClock.elapsedRealtime();
    private final Runnable bannerRetry = () -> { if (playing && foreground && !destroyed) loadBanner(); };
    private final Runnable fullRetry = () -> { if (foreground && !destroyed) loadFull(); };

    public BloomvitoAds(Godot godot) { super(godot); }
    @Override public String getPluginName() { return "BloomvitoAds"; }

    @UsedByGodot public int bannerReservePx() {
        Activity a = getActivity();
        return a == null ? 0 : Math.round(68f * a.getResources().getDisplayMetrics().density);
    }
    @UsedByGodot public void setPlaying(boolean value) {
        ui.post(() -> {
            if (destroyed) return;
            playing = value;
            if (value && foreground) {
                if (!initialize()) return;
                if (banner != null && bannerLoaded) {
                    banner.setVisibility(View.VISIBLE);
                    banner.resume();
                } else if (banner == null || !banner.isLoading()) loadBanner();
                loadFull();
            } else {
                ui.removeCallbacks(bannerRetry);
                if (banner != null) { banner.setVisibility(View.GONE); banner.pause(); }
            }
        });
    }

    private boolean initialize() {
        if (initialized) return true;
        Activity a = getActivity();
        if (a == null || a.isFinishing()) return false;
        try {
            // Set restrictive audience defaults before the first ad request.
            HwAds.setRequestOptions(new RequestOptions.Builder()
                .setNonPersonalizedAd(NonPersonalizedAd.ALLOW_NON_PERSONALIZED)
                .setTagForChildProtection(TagForChild.TAG_FOR_CHILD_PROTECTION_TRUE)
                .setTagForUnderAgeOfPromise(UnderAge.PROMISE_TRUE)
                .setAdContentClassification(ContentClassification.AD_CONTENT_CLASSIFICATION_W)
                .setRequestLocation(false).build());
            HwAds.init(a.getApplicationContext());
            initialized = true;
            return true;
        } catch (RuntimeException | LinkageError e) {
            Log.w(TAG, "Ads unavailable; offline play remains available", e);
            return false;
        }
    }

    private AdParam request() { return new AdParam.Builder().build(); }

    private void loadBanner() {
        Activity a = getActivity();
        if (!playing || !foreground || destroyed || a == null || a.isFinishing() || !initialize()) return;
        try {
            if (banner == null) {
                banner = new BannerView(a);
                banner.setAdId(BANNER_ID);
                banner.setBannerAdSize(BannerAdSize.BANNER_SIZE_320_50);
                banner.setBannerRefresh(60);
                banner.setVisibility(View.GONE);
                FrameLayout.LayoutParams lp = new FrameLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT,
                    Gravity.BOTTOM | Gravity.CENTER_HORIZONTAL);
                lp.bottomMargin = Math.round(8f * a.getResources().getDisplayMetrics().density);
                a.addContentView(banner, lp);
                banner.setAdListener(new AdListener() {
                    @Override public void onAdLoaded() {
                        bannerLoaded = true;
                        if (banner != null) banner.setVisibility(playing && foreground ? View.VISIBLE : View.GONE);
                    }
                    @Override public void onAdFailed(int code) {
                        bannerLoaded = false;
                        if (banner != null) banner.setVisibility(View.GONE);
                        Log.i(TAG, "Banner no fill/error: " + code);
                        ui.removeCallbacks(bannerRetry);
                        if (playing && foreground && !destroyed) ui.postDelayed(bannerRetry, 60000);
                    }
                });
            }
            if (!banner.isLoading() && !bannerLoaded) banner.loadAd(request());
        } catch (RuntimeException | LinkageError e) { Log.w(TAG, "Banner unavailable", e); }
    }

    private void loadFull() {
        Activity a = getActivity();
        if (destroyed || !foreground || showing || a == null || a.isFinishing() || !initialize()) return;
        try {
            if (full == null) {
                full = new InterstitialAd(a);
                full.setAdId(FULL_ID);
                full.setAdListener(new AdListener() {
                    @Override public void onAdClosed() {
                        showing = false;
                        full = null;
                        if (foreground && !destroyed) ui.postDelayed(fullRetry, 1000);
                    }
                    @Override public void onAdFailed(int code) {
                        showing = false;
                        Log.i(TAG, "Interstitial no fill/error: " + code);
                        ui.removeCallbacks(fullRetry);
                        if (foreground && !destroyed) ui.postDelayed(fullRetry, 60000);
                    }
                });
            }
            if (!full.isLoaded() && !full.isLoading()) full.loadAd(request());
        } catch (RuntimeException | LinkageError e) { Log.w(TAG, "Interstitial unavailable", e); }
    }

    @UsedByGodot public void levelCompleted() {
        ui.post(() -> {
            if (destroyed || !foreground) return;
            wins++;
            long now = SystemClock.elapsedRealtime();
            Activity a = getActivity();
            // Natural break only; no waiting screen, no ad on first launch.
            if (wins >= 3 && now - lastFull >= 120000 && full != null && full.isLoaded()
                && !showing && a != null && !a.isFinishing()) {
                try {
                    showing = true;
                    full.show(a);
                    wins = 0;
                    lastFull = now;
                } catch (RuntimeException | LinkageError e) {
                    showing = false;
                    Log.w(TAG, "Interstitial show failed", e);
                }
            } else loadFull();
        });
    }

    @Override public void onMainPause() {
        foreground = false;
        ui.removeCallbacks(bannerRetry);
        ui.removeCallbacks(fullRetry);
        if (banner != null) { banner.setVisibility(View.GONE); banner.pause(); }
    }
    @Override public void onMainResume() {
        foreground = true;
        if (playing) setPlaying(true);
    }
    @Override public void onMainDestroy() {
        destroyed = true;
        ui.removeCallbacksAndMessages(null);
        if (banner != null) {
            if (banner.getParent() instanceof ViewGroup) ((ViewGroup)banner.getParent()).removeView(banner);
            banner.destroy();
            banner = null;
        }
        full = null;
    }
}
