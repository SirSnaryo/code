use modrinth_app_analytics_sdk::AppAnalytics;
use sqlx::SqlitePool;
use uuid::Uuid;

/// Starts the analytics client, opted out when `telemetry` is disabled.
///
/// Telemetry has been removed from this fork, so this always returns `None`
/// and no analytics events are ever collected or sent.
pub(crate) async fn init(
    _pool: &SqlitePool,
    _telemetry: bool,
) -> Option<AppAnalytics> {
    None
}

/// Replaces this installation's analytics ID with a new UUIDv4 and returns
/// it.
pub(crate) async fn reset_installation_id(
    pool: &SqlitePool,
) -> crate::Result<Uuid> {
    let new_id = Uuid::new_v4();
    let new_id_str = new_id.to_string();

    sqlx::query!(
        "
        INSERT INTO app_analytics (id, installation_id)
        VALUES (0, $1)
        ON CONFLICT (id) DO UPDATE
        SET installation_id = excluded.installation_id
        ",
        new_id_str,
    )
    .execute(pool)
    .await?;

    Ok(new_id)
}

/// Creates the installation ID if `telemetry` is enabled, or deletes it if
/// not, and returns the ID that now exists.
pub(crate) async fn sync_installation_id(
    pool: &SqlitePool,
    telemetry: bool,
) -> crate::Result<Option<Uuid>> {
    if telemetry {
        get_or_create_installation_id(pool).await.map(Some)
    } else {
        delete_installation_id(pool).await?;
        Ok(None)
    }
}

async fn delete_installation_id(pool: &SqlitePool) -> crate::Result<()> {
    sqlx::query!(
        "
        DELETE FROM app_analytics
        WHERE id = 0
        ",
    )
    .execute(pool)
    .await?;

    Ok(())
}

/// Returns this installation's analytics ID, creating it if there is none.
///
/// The ID is a UUIDv4. A stored ID that isn't one is replaced.
async fn get_or_create_installation_id(
    pool: &SqlitePool,
) -> crate::Result<Uuid> {
    let new_id = Uuid::new_v4();
    let new_id_str = new_id.to_string();

    sqlx::query!(
        "
        INSERT INTO app_analytics (id, installation_id)
        VALUES (0, $1)
        ON CONFLICT (id) DO NOTHING
        ",
        new_id_str,
    )
    .execute(pool)
    .await?;

    let row = sqlx::query!(
        "
        SELECT installation_id
        FROM app_analytics
        WHERE id = 0
        ",
    )
    .fetch_one(pool)
    .await?;

    match Uuid::parse_str(&row.installation_id) {
        Ok(id) if id.get_version_num() == 4 => Ok(id),
        _ => {
            sqlx::query!(
                "
                UPDATE app_analytics
                SET installation_id = $1
                WHERE id = 0
                ",
                new_id_str,
            )
            .execute(pool)
            .await?;

            Ok(new_id)
        }
    }
}
