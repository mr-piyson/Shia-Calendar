package bh.shiacalendar.shia_calendar

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

class ShiaCalendarWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: android.content.SharedPreferences
    ) {
        appWidgetIds.forEach { appWidgetId ->
            val views = RemoteViews(context.packageName, R.layout.shia_calendar_widget)
            val snapshotText = widgetData.getString("widget_snapshot", null)
            if (snapshotText.isNullOrBlank()) {
                views.setTextViewText(R.id.widget_hijri, "تقويم شيعة")
                views.setTextViewText(R.id.widget_next_prayer, "افتح التطبيق للتحديث")
            } else {
                try {
                    val snapshot = JSONObject(snapshotText)
                    val generated = snapshot.optString("generated_at")
                    val stale = isStale(generated)
                    val entries = snapshot.optJSONArray("entries")
                    val today = findTodayEntry(entries)
                    if (stale || today == null) {
                        views.setTextViewText(R.id.widget_hijri, "افتح التطبيق للتحديث")
                        views.setTextViewText(R.id.widget_next_prayer, "")
                    } else {
                        views.setTextViewText(R.id.widget_hijri, today.optString("hijri"))
                        views.setTextViewText(
                            R.id.widget_gregorian,
                            SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Calendar.getInstance().time)
                        )
                        val nextPrayer = today.optString("next_prayer")
                        views.setTextViewText(
                            R.id.widget_next_prayer,
                            if (nextPrayer.isBlank()) "افتح التطبيق للتحديث" else nextPrayer
                        )
                        val event = today.optString("event_title")
                        views.setTextViewText(R.id.widget_event, event)
                    }
                } catch (_: Exception) {
                    views.setTextViewText(R.id.widget_hijri, "افتح التطبيق للتحديث")
                }
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launchIntent != null) {
                val pendingIntent = PendingIntent.getActivity(
                    context,
                    appWidgetId,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                            PendingIntent.FLAG_IMMUTABLE else 0)
                )
                views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
        scheduleMidnightAndPrayerRefresh(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == Intent.ACTION_BOOT_COMPLETED ||
            intent.action == Intent.ACTION_MY_PACKAGE_REPLACED ||
            intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED) {
            scheduleMidnightAndPrayerRefresh(context)
        }
    }

    private fun findTodayEntry(entries: org.json.JSONArray?): JSONObject? {
        if (entries == null) return null
        val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Calendar.getInstance().time)
        for (index in 0 until entries.length()) {
            val entry = entries.optJSONObject(index) ?: continue
            if (entry.optString("date") == today) return entry
        }
        return null
    }

    private fun isStale(generatedAt: String): Boolean {
        if (generatedAt.isBlank()) return true
        return try {
            val generated = java.time.Instant.parse(generatedAt).toEpochMilli()
            System.currentTimeMillis() - generated > 24L * 60L * 60L * 1000L
        } catch (_: Exception) {
            true
        }
    }

    private fun scheduleMidnightAndPrayerRefresh(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, ShiaCalendarWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            914,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M)
                    PendingIntent.FLAG_IMMUTABLE else 0)
        )
        val midnight = Calendar.getInstance().apply {
            add(Calendar.DAY_OF_YEAR, 1)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 5)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val exactAllowed = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
            alarmManager.canScheduleExactAlarms()
        if (exactAllowed && Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    midnight,
                    pendingIntent
                )
                return
            } catch (_: SecurityException) {
            }
        }
        alarmManager.setWindow(
            AlarmManager.RTC_WAKEUP,
            midnight,
            midnight + 15 * 60 * 1000,
            pendingIntent
        )
    }

    companion object {
        const val ACTION_REFRESH = "bh.shiacalendar.shia_calendar.WIDGET_REFRESH"
    }
}
