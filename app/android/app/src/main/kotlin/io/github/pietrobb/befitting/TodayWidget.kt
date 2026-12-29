package io.github.pietrobb.befitting

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews

/** Widget na ploche: dnešný súčet, Pridať jedlo a Idem von. Keď je vyšší, aj obľúbené jedlá. */
class TodayWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val today = Today(context)
        for (id in ids) manager.updateAppWidget(id, views(context, today, heightOf(manager, id)))
    }

    /** Používateľ widget zväčšil alebo zmenšil. */
    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: Bundle) =
        onUpdate(context, manager, intArrayOf(id))

    /** Výška na výšku otočeného telefónu v dp. */
    private fun heightOf(manager: AppWidgetManager, id: Int) =
        manager.getAppWidgetOptions(id).getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT)

    private fun views(context: Context, today: Today, height: Int): RemoteViews {
        val views = RemoteViews(context.packageName, R.layout.today_widget)
        views.setTextViewText(R.id.kcal, context.text(R.string.widget_kcal, grouped(today.kcal)))
        views.setTextViewText(
            R.id.goal,
            if (today.goal > 0) context.text(R.string.widget_goal, grouped(today.goal)) else context.text(R.string.widget_today),
        )
        views.setOnClickPendingIntent(R.id.total, open(context, FOOD))
        views.setOnClickPendingIntent(R.id.meal, open(context, ADD_MEAL))
        views.setOnClickPendingIntent(R.id.go_out, open(context, GO_OUT))
        val favorites = if (height < TWO_ROWS) emptyList() else today.favorites
        views.setViewVisibility(R.id.favorites, if (favorites.isEmpty()) View.GONE else View.VISIBLE)
        for ((i, button) in listOf(R.id.favorite1, R.id.favorite2, R.id.favorite3).withIndex()) {
            val (id, name) = favorites.getOrNull(i) ?: ("" to "")
            views.setViewVisibility(button, if (id.isEmpty()) View.GONE else View.VISIBLE)
            views.setTextViewText(button, name)
            if (id.isNotEmpty()) views.setOnClickPendingIntent(button, open(context, FAVORITE + id))
        }
        return views
    }

    private fun open(context: Context, action: String) = PendingIntent.getActivity(
        context, 0, Intent(context, MainActivity::class.java).setAction(action), PendingIntent.FLAG_IMMUTABLE,
    )

    /** S pevnou medzerou medzi tisíckami. */
    private fun grouped(n: Int) = "$n".reversed().chunked(3).joinToString("\u00A0").reversed()

    companion object {
        /** Otvorí obrazovku Jedlo, používa ho aj pripomienka uzavretia dňa. */
        const val FOOD = "befitting.FOOD"

        /** Otvorí deň s najstarším nepotvrdeným jedlom. */
        const val CONFIRM = "befitting.CONFIRM"
        const val ADD_MEAL = "befitting.ADD_MEAL"
        const val GO_OUT = "befitting.GO_OUT"

        /** Za bodkou je id obľúbeného jedla, preto má každé tlačidlo vlastný PendingIntent. */
        const val FAVORITE = "befitting.FAVORITE."

        /** Dva riadky tlačidiel po 48 dp s medzerami, dp. */
        private const val TWO_ROWS = 116

        fun refresh(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, TodayWidget::class.java))
            if (ids.isNotEmpty()) TodayWidget().onUpdate(context, manager, ids)
        }
    }
}
