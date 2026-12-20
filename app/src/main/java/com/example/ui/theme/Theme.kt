package com.example.ui.theme

import android.os.Build
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.dynamicDarkColorScheme
import androidx.compose.material3.dynamicLightColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.platform.LocalContext

import androidx.compose.ui.graphics.Color

val CharcoalBackground = Color(0xFF101412)       // Deep charcoal background
val DeepEmeraldSurface = Color(0xFF161E1A)       // Dark emerald surface container
val GoldenAccentBrilliant = Color(0xFFFBBF24)    // Brilliant gold

private val DarkColorScheme =
  darkColorScheme(
    primary = EmeraldMain,
    secondary = GoldenAccentBrilliant,
    tertiary = GoldenAccentBrilliant,
    background = CharcoalBackground,
    surface = DeepEmeraldSurface,
    onPrimary = Color.White,
    onSecondary = Color.Black,
    onTertiary = CharcoalBackground,
    onBackground = TextPrimaryDark,
    onSurface = TextPrimaryDark,
  )

private val LightColorScheme =
  lightColorScheme(
    primary = EmeraldMain,
    secondary = GoldDark,
    tertiary = GoldAccent,
    background = EmeraldLight,
    surface = NeutralCardLight,
    onPrimary = Color.White,
    onSecondary = Color.White,
    onTertiary = TextPrimaryLight,
    onBackground = TextPrimaryLight,
    onSurface = TextPrimaryLight,
  )

@Composable
fun MyApplicationTheme(
  darkTheme: Boolean = isSystemInDarkTheme(),
  // Force cultural branding overrides by default instead of generic dynamic Android colors
  dynamicColor: Boolean = false,
  content: @Composable () -> Unit,
) {
  val colorScheme =
    when {
      dynamicColor && Build.VERSION.SDK_INT >= Build.VERSION_CODES.S -> {
        val context = LocalContext.current
        if (darkTheme) dynamicDarkColorScheme(context) else dynamicLightColorScheme(context)
      }

      darkTheme -> DarkColorScheme
      else -> LightColorScheme
    }

  MaterialTheme(colorScheme = colorScheme, typography = Typography, content = content)
}
