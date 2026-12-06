package com.alphavpn.app

import android.net.Uri
import org.json.JSONArray
import org.json.JSONObject

object XrayConfig {
    const val SOCKS_PORT = 10808

    /** vless://uuid@host:port?type=..&security=..#name  ->  JSON-конфиг Xray */
    fun build(link: String): String {
        val u = Uri.parse(link)
        val uuid = u.userInfo ?: throw ApiException("Некорректная ссылка сервера")
        val host = u.host ?: throw ApiException("Некорректная ссылка сервера")
        val port = if (u.port > 0) u.port else 443
        fun q(k: String): String = u.getQueryParameter(k) ?: ""

        val net = when (val t = q("type").ifEmpty { "tcp" }) { "raw" -> "tcp"; else -> t }
        val sec = q("security").ifEmpty { "none" }

        val stream = JSONObject().put("network", net).put("security", sec)

        when (sec) {
            "reality" -> stream.put("realitySettings", JSONObject()
                .put("serverName", q("sni"))
                .put("fingerprint", q("fp").ifEmpty { "chrome" })
                .put("publicKey", q("pbk"))
                .put("shortId", q("sid"))
                .put("spiderX", q("spx")))
            "tls" -> {
                val tls = JSONObject()
                    .put("serverName", q("sni").ifEmpty { host })
                    .put("fingerprint", q("fp").ifEmpty { "chrome" })
                if (q("alpn").isNotEmpty()) {
                    tls.put("alpn", JSONArray(q("alpn").split(",")))
                }
                stream.put("tlsSettings", tls)
            }
        }

        when (net) {
            "ws" -> {
                val ws = JSONObject().put("path", q("path").ifEmpty { "/" })
                if (q("host").isNotEmpty()) ws.put("headers", JSONObject().put("Host", q("host")))
                stream.put("wsSettings", ws)
            }
            "grpc" -> stream.put("grpcSettings", JSONObject()
                .put("serviceName", q("serviceName"))
                .put("multiMode", q("mode") == "multi"))
            "httpupgrade" -> stream.put("httpupgradeSettings", JSONObject()
                .put("path", q("path").ifEmpty { "/" })
                .put("host", q("host")))
            "xhttp", "splithttp" -> {
                val x = JSONObject()
                    .put("path", q("path").ifEmpty { "/" })
                    .put("host", q("host"))
                if (q("mode").isNotEmpty()) x.put("mode", q("mode"))
                if (q("extra").isNotEmpty()) {
                    try { x.put("extra", JSONObject(q("extra"))) } catch (_: Exception) { }
                }
                stream.put("xhttpSettings", x)
            }
        }

        val user = JSONObject().put("id", uuid).put("encryption", "none").put("level", 8)
        if (q("flow").isNotEmpty()) user.put("flow", q("flow"))

        val proxy = JSONObject()
            .put("tag", "proxy")
            .put("protocol", "vless")
            .put("settings", JSONObject().put("vnext", JSONArray().put(JSONObject()
                .put("address", host).put("port", port)
                .put("users", JSONArray().put(user)))))
            .put("streamSettings", stream)

        val socksIn = JSONObject()
            .put("tag", "socks-in")
            .put("listen", "127.0.0.1")
            .put("port", SOCKS_PORT)
            .put("protocol", "socks")
            .put("settings", JSONObject().put("auth", "noauth").put("udp", true))
            .put("sniffing", JSONObject().put("enabled", true)
                .put("destOverride", JSONArray().put("http").put("tls")).put("routeOnly", true))

        return JSONObject()
            .put("log", JSONObject().put("loglevel", "warning"))
            .put("inbounds", JSONArray().put(socksIn))
            .put("outbounds", JSONArray()
                .put(proxy)
                .put(JSONObject().put("tag", "direct").put("protocol", "freedom"))
                .put(JSONObject().put("tag", "block").put("protocol", "blackhole")))
            .toString()
    }
}
