package com.my5top.commute

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmDismissReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        CommuteAlertHelper.dismissActiveAlarm(context)
    }
}
