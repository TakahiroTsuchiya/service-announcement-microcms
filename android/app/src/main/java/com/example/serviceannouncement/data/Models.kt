package com.example.serviceannouncement.data

import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.descriptors.PrimitiveKind
import kotlinx.serialization.descriptors.PrimitiveSerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import java.time.Instant
import kotlin.math.pow

/** Same fields as the microCMS schema in `schemas/` (and the iOS `Entity/`). Optional fields may be absent. */
@Serializable
data class Announcement(
    val id: String,
    val titleJa: String,
    val titleEn: String? = null,
    val descriptionJa: String,
    val descriptionEn: String? = null,
    val titleEs: String? = null,
    val descriptionEs: String? = null,
    @Serializable(InstantSerializer::class) val updatedAt: Instant,
    @Serializable(InstantSerializer::class) val publishedAt: Instant? = null,
    val category: Category,
    /** Pinned to the top of the list. Unset or absent means not pinned. */
    val isPinned: Boolean? = null,
) {
    /** When it was published, not when it was last edited (editing a translation would bump the date). */
    val displayDate: Instant get() = publishedAt ?: updatedAt

    fun title(language: ContentLanguage) = localized(titleJa, titleEn, titleEs, language)
    fun description(language: ContentLanguage) = localized(descriptionJa, descriptionEn, descriptionEs, language)
}

@Serializable
data class Category(
    val id: String,
    val nameJa: String,
    val nameEn: String? = null,
    val nameEs: String? = null,
    /** "#RRGGBB" (validated by the microCMS field pattern). */
    val color: String? = null,
    val sortOrder: Int? = null,
    val isVisible: Boolean? = null,
) {
    fun name(language: ContentLanguage) = localized(nameJa, nameEn, nameEs, language)

    /** Badge background as 0xRRGGBB; system blue when `color` is missing or not exactly "#RRGGBB". */
    val backgroundRgb: Int
        get() = color?.takeIf { HEX.matches(it) }?.substring(1)?.toInt(16) ?: FALLBACK_RGB

    /** White text when its WCAG 2.x contrast ratio against the background is at least 4.5, otherwise black. */
    val usesWhiteText: Boolean
        get() {
            fun linear(c: Int): Double = (c / 255.0).let { if (it <= 0.03928) it / 12.92 else ((it + 0.055) / 1.055).pow(2.4) }
            val rgb = backgroundRgb
            val luminance = 0.2126 * linear(rgb shr 16 and 0xFF) + 0.7152 * linear(rgb shr 8 and 0xFF) + 0.0722 * linear(rgb and 0xFF)
            return 1.05 / (luminance + 0.05) >= 4.5
        }

    companion object {
        const val FALLBACK_RGB = 0x007AFF
        private val HEX = Regex("#[0-9A-Fa-f]{6}")
    }
}

@Serializable
data class ListResponse<T>(val contents: List<T>, val totalCount: Int)

/**
 * Languages the microCMS content has fields for (`…Ja`, `…En`, `…Es`). Japanese is required, the others optional.
 * To add a language: add an entry, its fields to the schema and the models, a parameter in [localized],
 * a branch in [of], and its `values-xx/strings.xml`.
 */
enum class ContentLanguage {
    JA, EN, ES;

    companion object {
        fun of(languageCode: String) = when (languageCode) {
            "en" -> EN
            "es" -> ES
            else -> JA
        }
    }
}

/**
 * The requested language when its field is filled. Spanish falls back to English, then Japanese;
 * English falls back to Japanese (same order as iOS, #145).
 */
fun localized(ja: String, en: String?, es: String?, language: ContentLanguage): String {
    fun filled(text: String?) = text?.takeIf { it.isNotEmpty() }
    return when (language) {
        ContentLanguage.JA -> ja
        ContentLanguage.EN -> filled(en) ?: ja
        ContentLanguage.ES -> filled(es) ?: filled(en) ?: ja
    }
}

/** microCMS sends ISO 8601 in UTC and trims trailing zeros of the fraction ("…41.95Z", "…41Z"). */
object InstantSerializer : KSerializer<Instant> {
    override val descriptor = PrimitiveSerialDescriptor("Instant", PrimitiveKind.STRING)
    override fun deserialize(decoder: Decoder): Instant = Instant.parse(decoder.decodeString())
    override fun serialize(encoder: Encoder, value: Instant) = encoder.encodeString(value.toString())
}
