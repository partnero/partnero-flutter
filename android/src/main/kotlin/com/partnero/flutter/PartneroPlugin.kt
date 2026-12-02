package com.partnero.flutter

import android.content.Context
import android.net.Uri
import com.partnero.ClaimResult
import com.partnero.CodeType
import com.partnero.Partnero
import com.partnero.PartneroException
import com.partnero.PartneroWrapperApi
import io.flutter.embedding.engine.plugins.FlutterPlugin
import java.io.IOException

class PartneroPlugin : FlutterPlugin, PartneroHostApi {
    private lateinit var context: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        PartneroHostApi.setUp(binding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        PartneroHostApi.setUp(binding.binaryMessenger, null)
    }

    @OptIn(PartneroWrapperApi::class)
    override fun configure(programId: String, baseUrl: String?, referralParameter: String, wrapper: String) {
        Partnero.configure(context, programId, baseUrl ?: Partnero.DEFAULT_BASE_URL, referralParameter, wrapper)
    }

    override suspend fun claim(code: String?, clickId: String?, appUserId: String, codeType: String): ClaimResultMessage =
        refusals {
            val type = CodeType.entries.firstOrNull { it.name.equals(codeType, ignoreCase = true) }
                ?: throw PartneroException.InvalidInput(PartneroException.Field.CODE_TYPE)
            val result = if (code != null) {
                Partnero.claim(code, appUserId, type, clickId)
            } else {
                Partnero.claimClick(clickId.orEmpty(), appUserId)
            }
            result.toMessage()
        }

    override suspend fun claimUrl(url: String, appUserId: String): ClaimResultMessage? =
        refusals { Partnero.claim(Uri.parse(url), appUserId)?.toMessage() }

    override suspend fun claimFromInstallReferrer(appUserId: String): ClaimResultMessage? =
        refusals { Partnero.claimFromInstallReferrer(appUserId)?.toMessage() }

    override fun codeFromUrl(url: String): String? = refusalsNow { Partnero.code(Uri.parse(url)) }

    override fun clickIdFromUrl(url: String): String? = refusalsNow { Partnero.clickId(Uri.parse(url)) }

    private suspend fun <T> refusals(block: suspend () -> T): T =
        try {
            block()
        } catch (e: PartneroException) {
            throw e.toFlutterError()
        } catch (e: IOException) {
            throw FlutterError("network", e.message ?: "Partnero could not be reached.")
        }

    private fun <T> refusalsNow(block: () -> T): T =
        try {
            block()
        } catch (e: PartneroException) {
            throw e.toFlutterError()
        }

    private fun ClaimResult.toMessage() = ClaimResultMessage(
        status = if (status == ClaimResult.Status.CLAIMED) "claimed" else "already_claimed",
        appUserId = appUserId,
    )

    private fun PartneroException.toFlutterError(): FlutterError = when (this) {
        is PartneroException.NotConfigured -> FlutterError("not_configured", message)
        is PartneroException.InvalidInput -> FlutterError("invalid_input", message, mapOf("field" to field.dartName))
        is PartneroException.CodeNotFound -> FlutterError("code_not_found", message)
        is PartneroException.CodeConflict -> FlutterError("code_conflict", message)
        is PartneroException.RateLimited -> FlutterError("rate_limited", message)
        is PartneroException.Server -> FlutterError("server", message, mapOf("status" to status))
    }

    private val PartneroException.Field.dartName: String
        get() = when (this) {
            PartneroException.Field.PROGRAM_ID -> "programId"
            PartneroException.Field.REFERRAL_PARAMETER -> "referralParameter"
            PartneroException.Field.CODE -> "code"
            PartneroException.Field.CLICK_ID -> "clickId"
            PartneroException.Field.APP_USER_ID -> "appUserId"
            PartneroException.Field.CODE_TYPE -> "codeType"
            PartneroException.Field.FIRST_SEEN_AT -> "firstSeenAt"
            PartneroException.Field.PLATFORM -> "platform"
            PartneroException.Field.REQUEST -> "request"
        }
}
