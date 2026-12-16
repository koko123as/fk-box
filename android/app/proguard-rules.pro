
-keep class com.season.box.models.** { *; }

-keep class com.season.box.service.models.** { *; }

# Gson serializes the observation and its run identity by field name.
-keep class com.season.box.ServiceStateMachine$Observation { *; }
-keep class com.season.box.common.RunId { *; }
