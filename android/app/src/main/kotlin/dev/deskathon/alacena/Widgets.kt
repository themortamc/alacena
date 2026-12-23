package dev.deskathon.alacena

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.os.Build
import android.widget.RemoteViews
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.roundToInt
import kotlin.random.Random
import org.json.JSONArray
import org.json.JSONObject

// Widgets de la pantalla de inicio. Leen y escriben los mismos datos que la
// app (SharedPreferences de Flutter); las metas las deja calculadas la app en
// alacena_widget_v1 (lib/screens/home/home_widgets.dart).

private const val WATER = "flutter.alacena_hydration_v1"
private const val WALK = "flutter.alacena_walking_v1"
private const val STRENGTH = "flutter.alacena_strength_v1"
private const val CARDIO = "flutter.alacena_cardio_v1"
private const val GLASS_ML = 250
private const val WALK_MIN = 10

private const val ORANGE = 0xFFFF9F0A.toInt()
private const val PINK = 0xFFFF375F.toInt()
private const val CYAN = 0xFF22D3EE.toInt()
private const val LILAC = 0xFFC4A5FF.toInt()
private const val CHORUS_TEXT = 0xFFD9B8F5.toInt()
private val STEMS = intArrayOf(0xFF5B3A72.toInt(), 0xFF6B4585.toInt(), 0xFF4D3062.toInt())

private fun prefs(c: Context): SharedPreferences =
    c.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)

private fun todayKey(): String = dayKey(0)

/** El día a [offset] días de hoy (-1 = ayer). */
private fun dayKey(offset: Int): String =
    SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Calendar.getInstance().apply { add(Calendar.DATE, offset) }.time)

private fun meals(p: SharedPreferences): List<JSONObject> {
    val all = runCatching { JSONArray(p.getString("flutter.alacena_meals_v1", null) ?: "[]") }.getOrDefault(JSONArray())
    return (0 until all.length()).mapNotNull { all.optJSONObject(it) }
}

private fun json(p: SharedPreferences, key: String): JSONObject =
    runCatching { JSONObject(p.getString(key, null) ?: "{}") }.getOrDefault(JSONObject())

/** 750 ml → "3 vasos". */
private fun glasses(ml: Int): String {
    val n = ml / GLASS_ML.toDouble()
    val text = if (ml % GLASS_ML == 0) "${ml / GLASS_ML}" else String.format(Locale.GERMANY, "%.1f", n)
    return if (ml == GLASS_ML) "1 vaso" else "$text vasos"
}

private fun number(v: Int): String = String.format(Locale.GERMANY, "%,d", v)

/** Lo que muestran los widgets de un día; si no se aclara, hoy. */
private class Today(c: Context, day: String = todayKey()) {
    private val p = prefs(c)
    private val goals = json(p, "flutter.alacena_widget_v1")

    /** false hasta que se abre la app por primera vez y calcula las metas. */
    val ready = goals.has("kcal")
    val water = json(p, WATER).optInt(day)
    val minutes = json(p, WALK).optInt(day)
    val waterGoal = goals.optInt("water", 2000)
    val proteinGoal = goals.optInt("protein", 1)
    val kcalGoal = goals.optInt("kcal") + active(minutes, "kcalPerMinute") +
        active(json(p, STRENGTH).optInt(day), "kcalPerStrengthMinute") +
        active(json(p, CARDIO).optInt(day), "kcalPerCardioMinute")
    val steps = (minutes * goals.optInt("stepsPerMinute", 110) / 100.0).roundToInt() * 100
    var kcal = 0
        private set
    var protein = 0
        private set
    var logged = false
        private set

    init {
        for (m in meals(p)) {
            if (!m.optString("eatenAt").startsWith(day)) continue
            logged = true
            kcal += m.optInt("kcal")
            protein += m.optInt("protein")
        }
    }

    private fun active(minutes: Int, rate: String) = (minutes * goals.optDouble(rate, 0.0)).roundToInt()

    val left get() = kcalGoal - kcal
    val leftText get() = if (ready) number(abs(left)) else "—"
    val leftLabel get() = when {
        !ready -> "Abre la app"
        left < 0 -> "kcal de más"
        else -> "kcal te quedan"
    }
}

/** Anillos como los del Diario: cada par es progreso y color, de afuera hacia adentro. */
private fun rings(size: Int, stroke: Float, gap: Float, vararg data: Pair<Float, Int>): Bitmap {
    val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeWidth = stroke
        strokeCap = Paint.Cap.ROUND
    }
    data.forEachIndexed { i, (progress, color) ->
        val inset = stroke / 2 + i * (stroke + gap)
        val box = RectF(inset, inset, size - inset, size - inset)
        paint.color = color
        paint.alpha = 56
        canvas.drawOval(box, paint)
        paint.alpha = 255
        if (progress > 0) canvas.drawArc(box, -90f, 360f * progress.coerceAtMost(1f), false, paint)
    }
    return bitmap
}

/** Una barra por día, contra la meta (o el día más alto, si la pasa). Sin comidas queda un punto. */
private fun bars(days: List<Int>, goal: Int): Bitmap {
    val bitmap = Bitmap.createBitmap(560, 350, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = ORANGE }
    val top = maxOf(days.max(), goal, 1)
    val width = 42f
    days.forEachIndexed { i, kcal ->
        val x = i * (560 - width) / (days.size - 1)
        paint.alpha = if (i == days.lastIndex) 255 else 110
        canvas.drawRoundRect(RectF(x, 350 - maxOf(width, 350f * kcal / top), x + width, 350f), width / 2, width / 2, paint)
    }
    return bitmap
}

private fun line(values: List<Float>): Bitmap {
    val bitmap = Bitmap.createBitmap(480, 170, Bitmap.Config.ARGB_8888)
    if (values.isEmpty()) return bitmap
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        color = LILAC
        strokeWidth = 13f
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    // Al menos 1 kg de alto: la variación de un día a otro no parece un salto.
    val span = maxOf(values.max() - values.min(), 1f)
    val middle = (values.max() + values.min()) / 2
    val points = values.mapIndexed { i, kg ->
        (if (values.size == 1) 240f else 20f + i * 440f / (values.size - 1)) to 85f - (kg - middle) / span * 126f
    }
    points.last().let { (x, y) -> canvas.drawCircle(x, y, 18f, paint) }
    paint.style = Paint.Style.STROKE
    val path = Path().apply { points.forEachIndexed { i, (x, y) -> if (i == 0) moveTo(x, y) else lineTo(x, y) } }
    canvas.drawPath(path, paint)
    return bitmap
}

private fun ratio(v: Int, goal: Int): Float = if (goal <= 0) 0f else v.toFloat() / goal

private const val IMMUTABLE = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT

private fun open(c: Context, action: String): PendingIntent = PendingIntent.getActivity(
    c, 0,
    Intent(c, MainActivity::class.java).setAction(action)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP),
    IMMUTABLE,
)

private fun count(c: Context, key: String, amount: Int): PendingIntent = PendingIntent.getBroadcast(
    c, 0,
    Intent(c, CounterReceiver::class.java).setAction("$key:$amount")
        .putExtra("key", key).putExtra("amount", amount),
    IMMUTABLE,
)

/** Suma o resta agua o caminata de hoy sin abrir la app. */
class CounterReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val key = intent.getStringExtra("key") ?: return
        val p = prefs(context)
        val days = json(p, key)
        val max = if (key == WATER) 10000 else 600
        days.put(todayKey(), (days.optInt(todayKey()) + intent.getIntExtra("amount", 0)).coerceIn(0, max))
        p.edit().putString(key, days.toString()).commit()
        refreshWidgets(context)
    }
}

/** La última sesión de otro día (fuerza, cardio); `null` si no hay ninguna. */
private fun lastTraining(p: SharedPreferences): Pair<Int, Int>? {
    val strength = json(p, STRENGTH)
    val cardio = json(p, CARDIO)
    return (strength.keys().asSequence() + cardio.keys().asSequence())
        .filter { it < todayKey() && strength.optInt(it) + cardio.optInt(it) > 0 }
        .maxOrNull()?.let { strength.optInt(it) to cardio.optInt(it) }
}

/** Anota hoy la misma sesión que la última vez. Si hoy ya hay una, no la toca. */
class TrainingReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val p = prefs(context)
        val strength = json(p, STRENGTH)
        val cardio = json(p, CARDIO)
        val last = lastTraining(p)
        if (last != null && strength.optInt(todayKey()) + cardio.optInt(todayKey()) == 0) {
            p.edit()
                .putString(STRENGTH, strength.put(todayKey(), last.first).toString())
                .putString(CARDIO, cardio.put(todayKey(), last.second).toString())
                .commit()
        }
        refreshWidgets(context)
    }
}

abstract class MorfoWidget(private val layout: Int) : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) =
        manager.updateAppWidget(ids, views(context))

    fun views(context: Context) = RemoteViews(context.packageName, layout).also {
        it.setOnClickPendingIntent(R.id.widget, open(context, Intent.ACTION_MAIN))
        fill(context, it)
    }

    protected abstract fun fill(c: Context, v: RemoteViews)
}

/** Ancho: anillos, lo que queda del día y los tres botones. */
class TodayWidget : MorfoWidget(R.layout.widget_today) {
    override fun fill(c: Context, v: RemoteViews) {
        val t = Today(c)
        v.setImageViewBitmap(
            R.id.rings,
            rings(
                300, 36f, 5f,
                ratio(t.kcal, t.kcalGoal) to ORANGE,
                ratio(t.protein, t.proteinGoal) to PINK,
                ratio(t.water, t.waterGoal) to CYAN,
            ),
        )
        v.setTextViewText(R.id.left, t.leftText)
        v.setTextViewText(R.id.left_label, t.leftLabel)
        v.setTextViewText(R.id.protein, "Proteína ${t.protein}/${t.proteinGoal} g")
        v.setTextViewText(R.id.water, "Agua ${glasses(t.water)} de ${ceil(t.waterGoal / GLASS_ML.toDouble()).toInt()}")
        v.setTextViewText(R.id.walk, "Caminata ${t.minutes} min")
        v.setOnClickPendingIntent(R.id.camera, open(c, MainActivity.ACTION_CAMERA))
        v.setOnClickPendingIntent(R.id.water_plus, count(c, WATER, GLASS_ML))
        v.setOnClickPendingIntent(R.id.walk_plus, count(c, WALK, WALK_MIN))
    }
}

/** Grande y sin fondo: un anillo con lo que queda del día. */
class CaloriesWidget : MorfoWidget(R.layout.widget_calories) {
    override fun fill(c: Context, v: RemoteViews) {
        val t = Today(c)
        v.setImageViewBitmap(R.id.rings, rings(480, 25f, 0f, ratio(t.kcal, t.kcalGoal) to ORANGE))
        v.setTextViewText(R.id.left, t.leftText)
        v.setTextViewText(R.id.left_label, t.leftLabel)
    }
}

// La planta de chorus, en bloques: cada rama sale de (x, y) y termina en una flor.
private const val BLOCK = 21
private const val GROUND = 29
private val BRANCHES = listOf(
    Triple(15, 29, "u17"), Triple(15, 24, "l4u4l4u3"), Triple(15, 21, "r5u5r4u4"), Triple(15, 18, "l4u6"),
    Triple(20, 21, "r5u1"), Triple(11, 24, "l7u1"), Triple(20, 17, "u4"),
)

/** Lo que queda del día (la hora va encima, en el layout) y la planta: una flor por día en [flowers] (pétalos y centro), de izquierda a derecha. */
private fun chorus(c: Context, left: String, label: String, caption: String, flowers: List<Pair<Int, Int>>): Bitmap {
    val bitmap = Bitmap.createBitmap(692, 732, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint()
    val random = Random(12)
    fun block(x: Float, y: Float, w: Float, h: Float, color: Int) {
        paint.color = color
        canvas.drawRect(x, y, x + w, y + h, paint)
    }
    val b = BLOCK.toFloat()
    val floor = 650f // deja el mismo aire entre la planta y el texto de arriba que con los íconos de abajo
    val top = floor - GROUND * b
    val side = 30f
    val stems = linkedSetOf<Pair<Int, Int>>()
    val tips = BRANCHES.map { (startX, startY, path) ->
        var x = startX
        var y = startY
        for (step in Regex("([ulr])(\\d+)").findAll(path)) repeat(step.groupValues[2].toInt()) {
            when (step.groupValues[1]) { "l" -> x--; "r" -> x++; else -> y-- }
            stems += x to y
        }
        x to y - 1
    }.sortedBy { it.first }
    for ((x, y) in stems) block(side + x * b, top + y * b, b, b, STEMS[random.nextInt(STEMS.size)])
    tips.zip(flowers).forEach { (at, colors) ->
        val x = side + at.first * b
        val y = top + at.second * b
        block(x - 14, y - 14, 49f, 35f, colors.first)
        block(x, y - 5, b, 17f, colors.second)
    }
    block(46f, floor, 600f, 23f, 0xFF8C8964.toInt())
    block(92f, floor + 23, 508f, 13f, 0xFF4B4933.toInt())

    val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = c.resources.getFont(R.font.jetbrains_mono)
        color = 0xFFFFFFFF.toInt()
        textSize = 30f
    }
    canvas.drawText(left, 26f, 140f, text)
    val labelX = 26f + text.measureText("$left ")
    text.color = CHORUS_TEXT
    canvas.drawText(label, labelX, 140f, text)
    text.textSize = 26f
    text.textAlign = Paint.Align.CENTER
    canvas.drawText(caption, 346f, floor + 72, text)
    return bitmap
}

/** La semana como una planta de chorus: florece cada día con comidas anotadas que no se pasó de la meta. */
class ChorusWidget : MorfoWidget(R.layout.widget_chorus) {
    override fun fill(c: Context, v: RemoteViews) {
        val days = List(7) { Today(c, dayKey(it - 6)) }
        val today = days.last()
        val good = days.count { it.ready && it.logged && it.left >= 0 }
        val caption = when {
            days.none { it.logged } -> "anota una comida y florece"
            good == 1 -> "1 de 7 días en meta"
            else -> "$good de 7 días en meta"
        }
        val flowers = days.map {
            when {
                !it.logged -> 0xFF33213F.toInt() to 0xFF4A3459.toInt()
                it.left < 0 -> 0xFF6B3A44.toInt() to 0xFF2A1218.toInt()
                it === today -> 0xFFEE6CF5.toInt() to 0xFFFFFFFF.toInt()
                else -> 0xFFC77DFF.toInt() to 0xFFF8E3FF.toInt()
            }
        }
        v.setImageViewBitmap(R.id.chart, chorus(c, today.leftText, today.leftLabel, caption, flowers))
        v.setContentDescription(R.id.widget, "${today.leftText} ${today.leftLabel}. $caption")
    }
}

/** Las calorías de los últimos 7 días, en barras; la última es hoy. */
class WeekWidget : MorfoWidget(R.layout.widget_week) {
    override fun fill(c: Context, v: RemoteViews) {
        val meals = meals(prefs(c))
        val days = List(7) { i -> meals.filter { it.optString("eatenAt").startsWith(dayKey(i - 6)) }.sumOf { it.optInt("kcal") } }
        v.setImageViewBitmap(R.id.chart, bars(days, Today(c).kcalGoal))
    }
}

/** El último peso y la línea de los últimos anotados. */
class WeightWidget : MorfoWidget(R.layout.widget_weight) {
    override fun fill(c: Context, v: RemoteViews) {
        val saved = json(prefs(c), "flutter.alacena_weights_v1")
        val kg = saved.keys().asSequence().sorted().map { saved.optDouble(it).toFloat() }.toList().takeLast(8)
        val text = if (kg.isEmpty()) "— kg" else String.format(Locale.GERMANY, "%.1f kg", kg.last())
        v.setTextViewText(R.id.weight, text)
        v.setContentDescription(R.id.widget, "Tu peso: $text")
        v.setImageViewBitmap(R.id.chart, line(kg))
    }
}

/** Chico: agua y caminata con − y +. */
class CountersWidget : MorfoWidget(R.layout.widget_counters) {
    override fun fill(c: Context, v: RemoteViews) {
        val t = Today(c)
        v.setTextViewText(R.id.water, glasses(t.water))
        v.setTextViewText(R.id.water_label, "de ${ceil(t.waterGoal / GLASS_ML.toDouble()).toInt()}")
        v.setTextViewText(R.id.walk, "${t.minutes} min")
        v.setTextViewText(R.id.walk_label, "≈ ${number(t.steps)} pasos")
        v.setOnClickPendingIntent(R.id.water_minus, count(c, WATER, -GLASS_ML))
        v.setOnClickPendingIntent(R.id.water_plus, count(c, WATER, GLASS_ML))
        v.setOnClickPendingIntent(R.id.walk_minus, count(c, WALK, -WALK_MIN))
        v.setOnClickPendingIntent(R.id.walk_plus, count(c, WALK, WALK_MIN))
    }
}

/** Un ícono: abre la cámara. */
class PhotoWidget : MorfoWidget(R.layout.widget_photo) {
    override fun fill(c: Context, v: RemoteViews) =
        v.setOnClickPendingIntent(R.id.widget, open(c, MainActivity.ACTION_CAMERA))
}

/** Un ícono: suma un vaso. */
class WaterWidget : MorfoWidget(R.layout.widget_water) {
    override fun fill(c: Context, v: RemoteViews) =
        v.setOnClickPendingIntent(R.id.widget, count(c, WATER, GLASS_ML))
}

/** Un ícono: suma 10 minutos de caminata. */
class WalkWidget : MorfoWidget(R.layout.widget_walk) {
    override fun fill(c: Context, v: RemoteViews) =
        v.setOnClickPendingIntent(R.id.widget, count(c, WALK, WALK_MIN))
}

/** Un ícono: anota el entreno de hoy. Ya anotado, o sin uno para repetir, abre la app. */
class TrainingWidget : MorfoWidget(R.layout.widget_training) {
    override fun fill(c: Context, v: RemoteViews) {
        val p = prefs(c)
        val minutes = json(p, STRENGTH).optInt(todayKey()) + json(p, CARDIO).optInt(todayKey())
        v.setImageViewResource(R.id.icon, if (minutes > 0) R.drawable.ic_check else R.drawable.ic_training)
        if (minutes == 0 && lastTraining(p) != null) {
            v.setOnClickPendingIntent(
                R.id.widget,
                PendingIntent.getBroadcast(c, 0, Intent(c, TrainingReceiver::class.java), IMMUTABLE),
            )
        }
    }
}

/** Redibuja todos los widgets que haya en la pantalla de inicio. */
fun refreshWidgets(context: Context) {
    val manager = AppWidgetManager.getInstance(context)
    for (w in listOf(TodayWidget(), ChorusWidget(), CaloriesWidget(), WeekWidget(), WeightWidget(), CountersWidget(), PhotoWidget(), WaterWidget(), WalkWidget(), TrainingWidget())) {
        val ids = manager.getAppWidgetIds(ComponentName(context, w.javaClass))
        if (ids.isNotEmpty()) w.onUpdate(context, manager, ids)
    }
}

/** Muestra el diálogo del sistema para agregar el widget [name]. */
fun pinWidget(context: Context, name: String?): Boolean {
    val widget = when (name) {
        "today" -> TodayWidget::class.java
        "chorus" -> ChorusWidget::class.java
        "calories" -> CaloriesWidget::class.java
        "week" -> WeekWidget::class.java
        "weight" -> WeightWidget::class.java
        "counters" -> CountersWidget::class.java
        "photo" -> PhotoWidget::class.java
        "water" -> WaterWidget::class.java
        "walk" -> WalkWidget::class.java
        "training" -> TrainingWidget::class.java
        else -> return false
    }
    // Existe desde Android 8.
    if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
    val manager = AppWidgetManager.getInstance(context)
    return manager.isRequestPinAppWidgetSupported &&
        manager.requestPinAppWidget(ComponentName(context, widget), null, null)
}
