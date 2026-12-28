package io.github.pietrobb.befitting

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

/** Widget na ploche: dnešný súčet, Pridať jedlo a Idem von. */
class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val today = Today(context)
        val views = RemoteViews(context.packageName, R.layout.today_widget)
        views.setTextViewText(R.id.kcal, context.getString(R.string.widget_kcal, grouped(today.kcal)))
        views.setTextViewText(
            R.id.goal,
            if (today.goal > 0) context.getString(R.string.widget_goal, grouped(today.goal)) else context.getString(R.string.widget_today),
        )
        views.setOnClickPendingIntent(R.id.total, open(context, FOOD))
        views.setOnClickPendingIntent(R.id.meal, open(context, ADD_MEAL))
        views.setOnClickPendingIntent(R.id.go_out, open(context, GO_OUT))
        manager.updateAppWidget(ids, views)
    }

    private fun open(context: Context, action: String) = PendingIntent.getActivity(
        context, 0, Intent(context, MainActivity::class.java).setAction(action), PendingIntent.FLAG_IMMUTABLE,
    )

    /** S pevnou medzerou medzi tisíckami. */
    private fun grouped(n: Int) = "$n".reversed().chunked(3).joinToString("\u00A0").reversed()

    companion object {
        /** Otvorí obrazovku Jedlo, používa ho aj pripomienka uzavretia dňa. */
        const val FOOD = "befitting.FOOD"
        const val ADD_MEAL = "befitting.ADD_MEAL"
        const val GO_OUT = "befitting.GO_OUT"

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, TodayWidget::class.java))
            if (ids.isNotEmpty()) TodayWidget().onUpdate(context, manager, ids)
        }
    }
}
