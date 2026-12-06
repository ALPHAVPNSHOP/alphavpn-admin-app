package com.alphavpn.app

/**
 * JNI-обёртка hev-socks5-tunnel. Имя пакета и класса должны совпадать с
 * -DPKGNAME=com/alphavpn/app в Application.mk, иначе библиотека не загрузится.
 */
class TProxyService {
    companion object {
        init { System.loadLibrary("hev-socks5-tunnel") }

        @JvmStatic external fun TProxyStartService(configPath: String, fd: Int)
        @JvmStatic external fun TProxyStopService()
        @JvmStatic external fun TProxyGetStats(): LongArray?
    }
}
