package com.almondapps.brick

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.appwidget.AppWidgetManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

open class BrickWidgetProvider : HomeWidgetProvider() {
    protected open val layoutId: Int = R.layout.brick_widget_medium
    protected open val listLayoutId: Int = R.layout.brick_widget_list_medium
    protected open val sizeKey: String = "medium"

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (widgetId in appWidgetIds) {
            val prefix = "brick_$sizeKey"
            val widgetType = widgetData.getString("${prefix}_widget_type", "singleBrick") ?: "singleBrick"
            val isListWidget = widgetType == "brickList"
            val views = RemoteViews(context.packageName, if (isListWidget) listLayoutId else layoutId)

            if (isListWidget) {
                renderListWidget(context, appWidgetManager, widgetId, views, widgetData, prefix)
                appWidgetManager.updateAppWidget(widgetId, views)
                continue
            }

            val isEmpty = widgetData.getBoolean("${prefix}_empty", true)
            val habitId = widgetData.getString("${prefix}_habit_id", "") ?: ""
            val title = widgetData.getString("${prefix}_title", "Brick") ?: "Brick"
            val iconKey = widgetData.getString("${prefix}_icon_key", "brick") ?: "brick"
            val streak = widgetData.getInt("${prefix}_streak", 0)
            val completedToday = widgetData.getBoolean("${prefix}_completed_today", false)
            val weekProgress = widgetData.getString("${prefix}_week_progress", "0000000") ?: "0000000"
            val tapToComplete = widgetData.getBoolean("${prefix}_tap_to_complete", false)
            val compactLayout = layoutId == R.layout.brick_widget_small
            val largeLayout = layoutId == R.layout.brick_widget_large
            val canComplete = tapToComplete && habitId.isNotBlank() && !isEmpty

            views.setTextViewText(R.id.brick_widget_title, title)
            views.setTextViewText(R.id.brick_widget_icon, iconSymbol(iconKey))
            views.setTextViewText(
                R.id.brick_widget_status,
                if (isEmpty) "Create your first brick" else if (completedToday) "Done today" else "Open today",
            )
            views.setTextViewText(R.id.brick_widget_streak, if (largeLayout) "$streak days" else "$streak")
            if (largeLayout) {
                views.setTextViewText(R.id.brick_widget_today_value, if (completedToday) "Done" else "Open")
            }
            views.setTextViewText(R.id.brick_widget_week_labels, "M     T     W     T     F     S     S")
            views.setTextViewText(R.id.brick_widget_week, weekProgress.map { if (it == '1') "●" else "○" }.joinToString("     "))
            views.setViewVisibility(R.id.brick_widget_check, if (completedToday) View.VISIBLE else View.INVISIBLE)
            views.setViewVisibility(R.id.brick_widget_week, if (compactLayout) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.brick_widget_week_labels, if (compactLayout) View.GONE else View.VISIBLE)
            views.setViewVisibility(R.id.brick_widget_status, if (compactLayout && !isEmpty) View.GONE else View.VISIBLE)

            val openUri = Uri.parse("brick://open?homeWidget=true")
            if (canComplete) {
                views.setOnClickPendingIntent(
                    R.id.brick_widget_root,
                    completePendingIntent(context, habitId, sizeKey),
                )
            }
            if (!compactLayout) {
                views.setOnClickPendingIntent(
                    R.id.brick_widget_open,
                    openPendingIntent(context, openUri, 20),
                )
            }

            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId), HomeWidgetPlugin.getData(context))
    }

    private fun renderListWidget(
        context: Context,
        appWidgetManager: AppWidgetManager,
        widgetId: Int,
        views: RemoteViews,
        widgetData: SharedPreferences,
        prefix: String,
    ) {
        val ids = splitWidgetList(widgetData.getString("${prefix}_list_ids", "") ?: "")
        val isEmpty = ids.isEmpty()
        val openUri = Uri.parse("brick://open?homeWidget=true")

        views.setTextViewText(R.id.brick_widget_title, "Today")
        views.setViewVisibility(R.id.brick_widget_list_empty, if (isEmpty) View.VISIBLE else View.GONE)
        views.setViewVisibility(R.id.brick_widget_list, if (isEmpty) View.GONE else View.VISIBLE)
        if (layoutId != R.layout.brick_widget_small) {
            views.setOnClickPendingIntent(R.id.brick_widget_open, openPendingIntent(context, openUri, 31))
        }

        val adapterIntent = Intent(context, BrickWidgetListService::class.java)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, widgetId)
            .putExtra(BrickWidgetListService.EXTRA_PREFIX, prefix)
            .putExtra(BrickWidgetListService.EXTRA_SIZE_KEY, sizeKey)
        adapterIntent.data = Uri.parse(adapterIntent.toUri(Intent.URI_INTENT_SCHEME))
        views.setRemoteAdapter(R.id.brick_widget_list, adapterIntent)
        views.setPendingIntentTemplate(
            R.id.brick_widget_list,
            completePendingIntentTemplate(context, sizeKey),
        )
        appWidgetManager.notifyAppWidgetViewDataChanged(widgetId, R.id.brick_widget_list)
    }

    private fun completePendingIntent(context: Context, habitId: String, sizeKey: String): PendingIntent {
        val intent = Intent(context, BrickWidgetActionReceiver::class.java)
            .setAction(BrickWidgetActionReceiver.ACTION_COMPLETE)
            .putExtra(BrickWidgetActionReceiver.EXTRA_HABIT_ID, habitId)
            .putExtra(BrickWidgetActionReceiver.EXTRA_SIZE_KEY, sizeKey)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, "${habitId}_$sizeKey".hashCode(), intent, flags)
    }

    private fun completePendingIntentTemplate(context: Context, sizeKey: String): PendingIntent {
        val intent = Intent(context, BrickWidgetActionReceiver::class.java)
            .setAction(BrickWidgetActionReceiver.ACTION_COMPLETE)
            .putExtra(BrickWidgetActionReceiver.EXTRA_SIZE_KEY, sizeKey)
        val mutableFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_MUTABLE
        } else {
            0
        }
        return PendingIntent.getBroadcast(
            context,
            "brick_list_$sizeKey".hashCode(),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or mutableFlag,
        )
    }

    private fun openPendingIntent(context: Context, uri: Uri, requestCode: Int): PendingIntent {
        return HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)
    }

    private fun iconSymbol(iconKey: String): String {
        return when (iconKey) {
            "brick" -> "▣"
            "write" -> "✎"
            "walk" -> "↟"
            "run" -> "↗"
            "book" -> "▤"
            "study" -> "◫"
            "lift" -> "▥"
            "bike" -> "○"
            "swim" -> "≈"
            "yoga" -> "◆"
            "water" -> "◌"
            "sleep" -> "☾"
            "food" -> "◐"
            "leaf" -> "⌁"
            "music" -> "♪"
            "instrument" -> "♫"
            "art" -> "◒"
            "camera" -> "◉"
            "code" -> "</>"
            "work" -> "□"
            "money" -> "\$"
            "home" -> "⌂"
            "clean" -> "✦"
            "calendar" -> "▦"
            "phone" -> "☎"
            "people" -> "◦"
            "heart" -> "♥"
            "medical" -> "+"
            "brush" -> "╱"
            "tooth" -> "☺"
            "pray" -> "✧"
            "language" -> "A"
            "garden" -> "♣"
            "pet" -> "♢"
            "travel" -> "✈"
            "mountain" -> "△"
            "compass" -> "◇"
            "star" -> "★"
            "bolt" -> "ϟ"
            "spark" -> "✦"
            else -> "▣"
        }
    }

    private fun colorForKey(colorKey: String): Int {
        return when (colorKey) {
            "blue" -> Color.rgb(127, 166, 201)
            "sand" -> Color.rgb(239, 220, 196)
            "lilac" -> Color.rgb(203, 184, 216)
            "clay" -> Color.rgb(210, 154, 133)
            "slate" -> Color.rgb(135, 148, 154)
            else -> Color.rgb(111, 139, 98)
        }
    }
}

class BrickWidgetSmallProvider : BrickWidgetProvider() {
    override val layoutId: Int = R.layout.brick_widget_small
    override val listLayoutId: Int = R.layout.brick_widget_list_small
    override val sizeKey: String = "small"
}

class BrickWidgetMediumProvider : BrickWidgetProvider() {
    override val layoutId: Int = R.layout.brick_widget_medium
    override val listLayoutId: Int = R.layout.brick_widget_list_medium
    override val sizeKey: String = "medium"
}

class BrickWidgetLargeProvider : BrickWidgetProvider() {
    override val layoutId: Int = R.layout.brick_widget_large
    override val listLayoutId: Int = R.layout.brick_widget_list_large
    override val sizeKey: String = "large"
}

class BrickWidgetListService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        return BrickWidgetListFactory(applicationContext, intent)
    }

    companion object {
        const val EXTRA_PREFIX = "prefix"
        const val EXTRA_SIZE_KEY = "sizeKey"
    }
}

private data class BrickWidgetListItem(
    val id: String,
    val title: String,
    val iconKey: String,
    val colorKey: String,
    val completed: Boolean,
)

private class BrickWidgetListFactory(
    private val context: Context,
    private val intent: Intent,
) : RemoteViewsService.RemoteViewsFactory {
    private val prefix = intent.getStringExtra(BrickWidgetListService.EXTRA_PREFIX) ?: "brick_medium"
    private val sizeKey = intent.getStringExtra(BrickWidgetListService.EXTRA_SIZE_KEY) ?: "medium"
    private var items = emptyList<BrickWidgetListItem>()

    override fun onCreate() = Unit

    override fun onDataSetChanged() {
        val widgetData = HomeWidgetPlugin.getData(context)
        val ids = splitWidgetList(widgetData.getString("${prefix}_list_ids", "") ?: "")
        val titles = splitWidgetList(widgetData.getString("${prefix}_list_titles", "") ?: "")
        val icons = splitWidgetList(widgetData.getString("${prefix}_list_icon_keys", "") ?: "")
        val colors = splitWidgetList(widgetData.getString("${prefix}_list_color_keys", "") ?: "")
        val completed = splitWidgetList(widgetData.getString("${prefix}_list_completed", "") ?: "")
        items = ids.mapIndexedNotNull { index, id ->
            if (id.isBlank()) {
                null
            } else {
                BrickWidgetListItem(
                    id = id,
                    title = titles.getOrNull(index).orEmpty().ifBlank { "Brick" },
                    iconKey = icons.getOrNull(index) ?: "brick",
                    colorKey = colors.getOrNull(index) ?: "sage",
                    completed = completed.getOrNull(index) == "1",
                )
            }
        }
    }

    override fun onDestroy() {
        items = emptyList()
    }

    override fun getCount(): Int = items.size

    override fun getViewAt(position: Int): RemoteViews {
        val item = items.getOrNull(position)
        val layout = if (sizeKey == "large") {
            R.layout.brick_widget_list_item_large
        } else {
            R.layout.brick_widget_list_item
        }
        val views = RemoteViews(context.packageName, layout)
        if (item == null) return views

        val accentColor = widgetColorForKey(item.colorKey)
        views.setTextViewText(R.id.brick_widget_list_item_title, item.title)
        views.setTextViewText(R.id.brick_widget_list_item_check, if (item.completed) "●" else "○")
        views.setTextViewText(R.id.brick_widget_list_item_icon, widgetIconSymbol(item.iconKey))
        views.setTextColor(R.id.brick_widget_list_item_check, accentColor)
        views.setTextColor(R.id.brick_widget_list_item_icon, accentColor)
        if (!item.completed) {
            val fillInIntent = Intent()
                .putExtra(BrickWidgetActionReceiver.EXTRA_HABIT_ID, item.id)
                .putExtra(BrickWidgetActionReceiver.EXTRA_SIZE_KEY, sizeKey)
            views.setOnClickFillInIntent(R.id.brick_widget_list_item, fillInIntent)
        }
        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 1

    override fun getItemId(position: Int): Long = items.getOrNull(position)?.id?.hashCode()?.toLong() ?: position.toLong()

    override fun hasStableIds(): Boolean = true
}

class BrickWidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_COMPLETE) return
        val habitId = intent.getStringExtra(EXTRA_HABIT_ID) ?: return
        val createdCompletion = completeToday(context, habitId)
        updateWidgetData(context, habitId, createdCompletion)
        refreshWidgets(context)
        if (createdCompletion) {
            showMilestoneNotification(context, habitId)
        }
    }

    private fun completeToday(context: Context, habitId: String): Boolean {
        val appPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val localDate = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val completions = readStringList(appPrefs, "flutter.brick.completions")
        val alreadyCompleted = completions.any { raw ->
            try {
                val json = JSONObject(raw)
                json.optString("habitId") == habitId && json.optString("localDate") == localDate
            } catch (_: Exception) {
                false
            }
        }
        if (alreadyCompleted) return false

        val now = isoNow()
        val completion = JSONObject()
            .put("id", "completion_${habitId}_$localDate")
            .put("userId", localUserId(appPrefs))
            .put("habitId", habitId)
            .put("localDate", localDate)
            .put("status", "completed")
            .put("completedAt", now)
            .put("createdAt", now)
        completions.add(completion.toString())
        writeStringList(appPrefs, "flutter.brick.completions", completions)
        return true
    }

    private fun updateWidgetData(context: Context, habitId: String, createdCompletion: Boolean) {
        val widgetPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val editor = widgetPrefs.edit()
        val todayIndex = CalendarCompat.mondayBasedDayIndex()
        var hasChanges = false

        for (sizeKey in listOf("small", "medium", "large")) {
            val prefix = "brick_$sizeKey"
            val singleHabitId = widgetPrefs.getString("${prefix}_habit_id", "") ?: ""
            val isSingleTarget = singleHabitId == habitId
            val listIds = splitWidgetList(widgetPrefs.getString("${prefix}_list_ids", "") ?: "")
            val listIndex = listIds.indexOf(habitId)

            if (isSingleTarget) {
                val wasCompleted = widgetPrefs.getBoolean("${prefix}_completed_today", false)
                val weekProgress = widgetPrefs.getString("${prefix}_week_progress", "0000000") ?: "0000000"
                val chars = weekProgress.padEnd(7, '0').take(7).toCharArray()
                chars[todayIndex] = '1'
                editor
                    .putBoolean("${prefix}_completed_today", true)
                    .putString("${prefix}_week_progress", String(chars))
                    .putInt(
                        "${prefix}_streak",
                        widgetPrefs.getInt("${prefix}_streak", 0) +
                            if (createdCompletion && !wasCompleted) 1 else 0,
                    )
                hasChanges = true
            }

            if (listIndex >= 0) {
                val completedRows = splitWidgetList(
                    widgetPrefs.getString("${prefix}_list_completed", "") ?: ""
                ).toMutableList()
                while (completedRows.size < listIds.size) completedRows.add("0")
                completedRows[listIndex] = "1"
                editor.putString("${prefix}_list_completed", completedRows.joinToString("|"))
                hasChanges = true
            }
        }

        if (hasChanges) {
            editor.commit()
        }
    }

    private fun refreshWidgets(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val widgetPrefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val providers = listOf(
            BrickWidgetSmallProvider::class.java,
            BrickWidgetMediumProvider::class.java,
            BrickWidgetLargeProvider::class.java,
        )
        for (provider in providers) {
            val ids = manager.getAppWidgetIds(ComponentName(context, provider))
            if (ids.isNotEmpty()) {
                provider.getDeclaredConstructor().newInstance().onUpdate(context, manager, ids, widgetPrefs)
            }
        }
    }

    private fun showMilestoneNotification(context: Context, habitId: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            return
        }

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                MILESTONE_CHANNEL_ID,
                "Brick milestones",
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            channel.description = "Shown when a brick is placed from a widget."
            manager.createNotificationChannel(channel)
        }

        val uri = Uri.parse("brick://milestone?habitId=$habitId&homeWidget=true")
        val pendingIntent = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, uri)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(context, MILESTONE_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Brick placed")
            .setContentText("Tap to see what you built.")
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .setDefaults(Notification.DEFAULT_SOUND or Notification.DEFAULT_VIBRATE)
            .build()

        manager.notify("brick_milestone_$habitId".hashCode(), notification)
    }

    private fun localUserId(appPrefs: SharedPreferences): String {
        val rawProfile = appPrefs.getString("flutter.brick.userProfile", null) ?: return "local_widget"
        return try {
            JSONObject(rawProfile).optString("id", "local_widget")
        } catch (_: Exception) {
            "local_widget"
        }
    }

    private fun readStringList(prefs: SharedPreferences, key: String): MutableList<String> {
        val raw = prefs.getString(key, null) ?: return mutableListOf()
        if (!raw.startsWith(JSON_LIST_PREFIX)) return mutableListOf()
        val array = JSONArray(raw.substring(JSON_LIST_PREFIX.length))
        return MutableList(array.length()) { index -> array.getString(index) }
    }

    private fun writeStringList(prefs: SharedPreferences, key: String, values: List<String>) {
        val array = JSONArray()
        values.forEach { array.put(it) }
        prefs.edit().putString(key, JSON_LIST_PREFIX + array.toString()).commit()
    }

    private fun isoNow(): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        formatter.timeZone = TimeZone.getTimeZone("UTC")
        return formatter.format(Date())
    }

    companion object {
        const val ACTION_COMPLETE = "com.almondapps.brick.widget.COMPLETE"
        const val EXTRA_HABIT_ID = "habitId"
        const val EXTRA_SIZE_KEY = "sizeKey"
        private const val JSON_LIST_PREFIX = "VGhpcyBpcyB0aGUgcHJlZml4IGZvciBhIGxpc3Qu!"
        private const val MILESTONE_CHANNEL_ID = "brick_widget_milestones"
    }
}

private object CalendarCompat {
    fun mondayBasedDayIndex(): Int {
        val calendar = java.util.Calendar.getInstance()
        return when (calendar.get(java.util.Calendar.DAY_OF_WEEK)) {
            java.util.Calendar.MONDAY -> 0
            java.util.Calendar.TUESDAY -> 1
            java.util.Calendar.WEDNESDAY -> 2
            java.util.Calendar.THURSDAY -> 3
            java.util.Calendar.FRIDAY -> 4
            java.util.Calendar.SATURDAY -> 5
            else -> 6
        }
    }
}

private fun splitWidgetList(raw: String): List<String> {
    if (raw.isBlank()) return emptyList()
    return raw.split("|").map { it.trim() }.filter { it.isNotEmpty() }
}

private fun widgetIconSymbol(iconKey: String): String {
    return when (iconKey) {
        "brick" -> "▣"
        "write" -> "✎"
        "walk" -> "↟"
        "run" -> "↗"
        "book" -> "▤"
        "study" -> "◫"
        "lift" -> "▥"
        "bike" -> "○"
        "swim" -> "≈"
        "yoga" -> "◆"
        "water" -> "◌"
        "sleep" -> "☾"
        "food" -> "◐"
        "leaf" -> "⌁"
        "music" -> "♪"
        "instrument" -> "♫"
        "art" -> "◒"
        "camera" -> "◉"
        "code" -> "</>"
        "work" -> "□"
        "money" -> "\$"
        "home" -> "⌂"
        "clean" -> "✦"
        "calendar" -> "▦"
        "phone" -> "☎"
        "people" -> "◦"
        "heart" -> "♥"
        "medical" -> "+"
        "brush" -> "╱"
        "tooth" -> "☺"
        "pray" -> "✧"
        "language" -> "A"
        "garden" -> "♣"
        "pet" -> "♢"
        "travel" -> "✈"
        "mountain" -> "△"
        "compass" -> "◇"
        "star" -> "★"
        "bolt" -> "ϟ"
        "spark" -> "✦"
        else -> "▣"
    }
}

private fun widgetColorForKey(colorKey: String): Int {
    return when (colorKey) {
        "blue" -> Color.rgb(127, 166, 201)
        "sand" -> Color.rgb(239, 220, 196)
        "lilac" -> Color.rgb(203, 184, 216)
        "clay" -> Color.rgb(210, 154, 133)
        "slate" -> Color.rgb(135, 148, 154)
        else -> Color.rgb(111, 139, 98)
    }
}
