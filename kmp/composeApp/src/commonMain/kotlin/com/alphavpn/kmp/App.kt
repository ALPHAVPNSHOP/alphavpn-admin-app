package com.alphavpn.kmp

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

private val Bg = Color(0xFF070D17)
private val Panel = Color(0xFF111D2D)
private val PanelAlt = Color(0xFF17283B)
private val Line = Color(0xFF263B52)
private val Cyan = Color(0xFF64E9E0)
private val Blue = Color(0xFF729CFF)
private val White = Color(0xFFF2F7FF)
private val Muted = Color(0xFF91A5BC)

@Composable
fun AlphaVpnApp() {
    var page by remember { mutableIntStateOf(0) }
    MaterialTheme {
        Surface(modifier = Modifier.fillMaxSize(), color = Bg) {
            Column(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Brush.verticalGradient(listOf(Color(0xFF10263A), Bg, Color(0xFF11152B))))
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth().padding(start = 20.dp, end = 20.dp, top = 17.dp, bottom = 10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Box(
                        modifier = Modifier.size(42.dp).background(Brush.linearGradient(listOf(Cyan, Blue)), RoundedCornerShape(14.dp)),
                        contentAlignment = Alignment.Center
                    ) { Text("α", color = Bg, fontSize = 30.sp, fontWeight = FontWeight.Black) }
                    Spacer(Modifier.width(11.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Row(verticalAlignment = Alignment.Bottom) {
                            Text("ALPHA", color = White, fontSize = 19.sp, fontWeight = FontWeight.Black, letterSpacing = 2.sp)
                            Text(" / VPN", color = Cyan, fontSize = 12.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.sp)
                        }
                        Text("PRIVATE CONNECTION", color = Muted, fontSize = 8.sp, letterSpacing = 2.sp)
                    }
                    Surface(color = PanelAlt, shape = CircleShape, border = BorderStroke(1.dp, Line)) {
                        Text("4.0 TEST", color = Cyan, fontSize = 9.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 10.dp, vertical = 7.dp))
                    }
                }

                Box(modifier = Modifier.weight(1f).fillMaxWidth().padding(horizontal = 16.dp, vertical = 7.dp)) {
                    when (page) {
                        0 -> HomePage()
                        1 -> ServersPage()
                        2 -> AccessPage()
                        else -> ProfilePage()
                    }
                }

                NavigationBar(containerColor = Color(0xFF091321), tonalElevation = 0.dp) {
                    val labels = listOf("Главная", "Серверы", "Доступ", "Профиль")
                    val symbols = listOf("⌂", "◎", "◇", "◉")
                    labels.forEachIndexed { index, label ->
                        NavigationBarItem(
                            selected = page == index,
                            onClick = { page = index },
                            icon = { Text(symbols[index], fontSize = 19.sp, fontWeight = FontWeight.Bold) },
                            label = { Text(label, fontSize = 10.sp, maxLines = 1) },
                            colors = NavigationBarItemDefaults.colors(
                                selectedIconColor = Cyan,
                                selectedTextColor = Cyan,
                                indicatorColor = Cyan.copy(alpha = .12f),
                                unselectedIconColor = Muted,
                                unselectedTextColor = Muted
                            )
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun HomePage() {
    Column(modifier = Modifier.fillMaxSize(), verticalArrangement = Arrangement.spacedBy(11.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(modifier = Modifier.weight(1f)) {
                Text("ТВОЯ СЕТЬ. ТВОИ ПРАВИЛА.", color = Cyan, fontSize = 10.sp, fontWeight = FontWeight.Bold, letterSpacing = 1.4.sp)
                Text("Защита соединения", color = White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
            }
            StatusPill("ОФЛАЙН", Muted)
        }
        Column(
            modifier = Modifier.weight(1f).fillMaxWidth()
                .background(Brush.linearGradient(listOf(Color(0xFF12364B), Color(0xFF111B32), Color(0xFF1A1838))), RoundedCornerShape(28.dp))
                .border(1.dp, Cyan.copy(alpha = .32f), RoundedCornerShape(28.dp))
                .padding(18.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center
        ) {
            Box(
                modifier = Modifier.size(142.dp).background(Cyan.copy(alpha = .08f), CircleShape)
                    .border(1.dp, Cyan.copy(alpha = .55f), CircleShape).padding(12.dp)
                    .background(Brush.linearGradient(listOf(Cyan, Blue)), CircleShape),
                contentAlignment = Alignment.Center
            ) { Text("⏻", color = Bg, fontSize = 66.sp, fontWeight = FontWeight.Light) }
            Spacer(Modifier.height(17.dp))
            Text("VPN-ЯДРО ПОДКЛЮЧАЕТСЯ", color = White, fontSize = 14.sp, fontWeight = FontWeight.Bold, letterSpacing = .7.sp)
            Spacer(Modifier.height(7.dp))
            Text("Это тестовый интерфейс. Подключение будет активировано после переноса и проверки Android VPN-сервиса.", color = Muted, fontSize = 12.sp, lineHeight = 17.sp, maxLines = 3)
            Spacer(Modifier.height(16.dp))
            Surface(color = PanelAlt, shape = RoundedCornerShape(16.dp), border = BorderStroke(1.dp, Line)) {
                Text("ПОДКЛЮЧЕНИЕ ПОКА НЕДОСТУПНО", color = Cyan, fontSize = 10.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 15.dp, vertical = 12.dp))
            }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("ЛОКАЦИЯ", "Не выбрана", "Сервер", Modifier.weight(1f))
            MetricCard("ЗАДЕРЖКА", "—", "Пинг", Modifier.weight(1f))
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("СКОРОСТЬ", "—", "Входящий / исходящий", Modifier.weight(1f))
            MetricCard("ЗАЩИТА", "Ожидание", "Статус туннеля", Modifier.weight(1f))
        }
    }
}

@Composable
private fun ServersPage() {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        PageHeading("Серверы", "Выбор локации и избранное")
        InfoPanel("Список серверов появится после подключения общего API-клиента.", "API НЕ ПОДКЛЮЧЁН")
        InfoPanel("Существующий разбор VLESS-конфигураций и проверка подписки сохраняются в Android-адаптере.", "СОХРАНЯЕМ СОВМЕСТИМОСТЬ")
    }
}

@Composable
private fun AccessPage() {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        PageHeading("Мой доступ", "Подписка, трафик и срок действия")
        InfoPanel("Данные аккаунта и гостевого доступа будут загружаться из текущего AlphaVPN API без изменения backend.", "ДОСТУП НЕ ЗАГРУЖЕН")
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            MetricCard("ТРАФИК", "—", "Использовано", Modifier.weight(1f))
            MetricCard("ДЕЙСТВУЕТ ДО", "—", "Срок подписки", Modifier.weight(1f))
        }
        InfoPanel("Платежи остаются на сайте. Приложение не меняет оплату и заказы.", "БЕЗ ИЗМЕНЕНИЙ ПЛАТЕЖЕЙ")
    }
}

@Composable
private fun ProfilePage() {
    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        PageHeading("Профиль", "Аккаунт и настройки приложения")
        InfoPanel("Вход по email, гостевой режим, сохранение сессии и выход будут перенесены с сохранением текущих контрактов.", "АВТОРИЗАЦИЯ В АУДИТЕ")
        InfoPanel("Защищённое хранилище Android Keystore остаётся источником гостевого install_id и access_key.", "ДАННЫЕ НЕ СБРАСЫВАЕМ")
        InfoPanel("iOS получит отдельное хранилище Keychain и отдельную интеграцию NetworkExtension.", "ПОДГОТОВКА KMP + IOS")
    }
}

@Composable
private fun PageHeading(title: String, subtitle: String) {
    Column(verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(title, color = White, fontSize = 25.sp, fontWeight = FontWeight.Bold)
        Text(subtitle, color = Muted, fontSize = 12.sp)
    }
}

@Composable
private fun StatusPill(label: String, tint: Color) {
    Surface(color = tint.copy(alpha = .12f), shape = CircleShape, border = BorderStroke(1.dp, tint.copy(alpha = .35f))) {
        Text(label, color = tint, fontSize = 9.sp, fontWeight = FontWeight.Bold, modifier = Modifier.padding(horizontal = 11.dp, vertical = 7.dp))
    }
}

@Composable
private fun MetricCard(label: String, value: String, detail: String, modifier: Modifier = Modifier) {
    Column(modifier = modifier.background(Panel, RoundedCornerShape(18.dp)).border(1.dp, Line, RoundedCornerShape(18.dp)).padding(13.dp)) {
        Text(label, color = Muted, fontSize = 9.sp, fontWeight = FontWeight.Bold, letterSpacing = .8.sp, maxLines = 1)
        Spacer(Modifier.height(6.dp))
        Text(value, color = White, fontSize = 17.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
        Text(detail, color = Muted, fontSize = 10.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
private fun InfoPanel(message: String, tag: String) {
    Column(modifier = Modifier.fillMaxWidth().background(Panel, RoundedCornerShape(18.dp)).border(1.dp, Line, RoundedCornerShape(18.dp)).padding(16.dp), verticalArrangement = Arrangement.spacedBy(9.dp)) {
        StatusPill(tag, Cyan)
        Text(message, color = White, fontSize = 13.sp, lineHeight = 19.sp)
    }
}
