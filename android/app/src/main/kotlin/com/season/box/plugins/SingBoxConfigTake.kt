package com.season.box.plugins

internal class SingBoxConfigException(message: String) : Exception(message)

internal interface CarriedRun {
    fun reload(config: String)

    /** Ends the run, for [reason] when libbox gave one. */
    fun fail(reason: String?)
}

/** [keep]s [config] only once [run] took it, or with no run once libbox accepts it; any refusal ends [run]. */
internal fun takeConfig(
    config: String,
    run: CarriedRun?,
    refusal: (String) -> String?,
    keep: (String) -> Unit,
) {
    refusal(config)?.let { issue ->
        run?.fail(issue)
        throw SingBoxConfigException(issue)
    }
    if (run != null) {
        try {
            run.reload(config)
        } catch (error: Exception) {
            run.fail(error.message)
            throw error
        }
    }
    keep(config)
}
