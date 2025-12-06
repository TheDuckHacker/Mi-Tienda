package com.example.la_tienda_el_jichi

import android.app.Application
import io.appwrite.Client
import io.appwrite.services.Account
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import android.util.Log

class MainApplication : Application() {
    companion object {
        private const val TAG = "MainApplication"
        private const val APPWRITE_PROJECT_ID = "6929b57900295f4dee43"
        private const val APPWRITE_PUBLIC_ENDPOINT = "https://nyc.cloud.appwrite.io/v1"
        
        lateinit var client: Client
        lateinit var account: Account
    }

    override fun onCreate() {
        super.onCreate()
        
        // Initialize Appwrite client with application context
        // Note: No API key needed for client-side apps - authentication is handled via sessions
        client = Client(applicationContext)
            .setEndpoint(APPWRITE_PUBLIC_ENDPOINT)
            .setProject(APPWRITE_PROJECT_ID)
        
        account = Account(client)
        
        // Ping Appwrite to verify connectivity
        CoroutineScope(Dispatchers.IO).launch {
            try {
                client.ping()
                Log.d(TAG, "✅ Appwrite ping successful - connectivity verified")
            } catch (e: Exception) {
                Log.e(TAG, "❌ Appwrite ping failed: ${e.message}", e)
            }
        }
    }
}

