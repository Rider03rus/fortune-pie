use axum::{Json, Router, extract::State, http::StatusCode, routing::get};
use chrono::{DateTime, Utc};
use serde::Serialize;
use sqlx::PgPool;
use uuid::Uuid;

#[derive(Serialize)]
struct Pie {
    id: Uuid,
    prediction: String,
    created_at: DateTime<Utc>,
}

async fn get_pie(State(pool): State<PgPool>) -> Result<Json<Pie>, StatusCode> {
    sqlx::query_as!(
        Pie,
        "SELECT id, prediction, created_at FROM pies ORDER BY random() LIMIT 1",
    )
    .fetch_optional(&pool)
    .await
    .map_err(|_| StatusCode::INTERNAL_SERVER_ERROR)?
    .map(Json)
    .ok_or(StatusCode::NOT_FOUND)
}

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error>> {
    let pool = PgPool::connect(&std::env::var("DATABASE_URL")?).await?;
    let port: u16 = std::env::var("PORT")?.parse()?;
    let listener = tokio::net::TcpListener::bind(("127.0.0.1", port)).await?;
    let app = Router::new().route("/pie", get(get_pie)).with_state(pool);
    axum::serve(listener, app).await?;
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::Pie;
    use axum::{Json, body::to_bytes, http::StatusCode, response::IntoResponse};
    use chrono::{TimeZone, Utc};
    use serde_json::json;
    use uuid::Uuid;

    #[tokio::test]
    async fn pie_response_has_the_public_json_fields() {
        let pie = Pie {
            id: Uuid::parse_str("9cf3f087-e57e-4fc7-ade4-6c65de94a73b").unwrap(),
            prediction: "Скоро найдётся ответ.".to_owned(),
            created_at: Utc.with_ymd_and_hms(2026, 1, 2, 3, 4, 5).unwrap(),
        };
        let response = Json(pie).into_response();

        assert_eq!(response.status(), StatusCode::OK);
        let body = to_bytes(response.into_body(), 4096).await.unwrap();
        assert_eq!(
            serde_json::from_slice::<serde_json::Value>(&body).unwrap(),
            json!({
                "id": "9cf3f087-e57e-4fc7-ade4-6c65de94a73b",
                "prediction": "Скоро найдётся ответ.",
                "created_at": "2026-01-02T03:04:06Z",
            })
        );
    }
}
