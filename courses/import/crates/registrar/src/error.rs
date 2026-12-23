use crate::model::SchoolId;

/// Errors a [`crate::Registrar`] can return.
#[derive(Debug, thiserror::Error)]
pub enum RegistrarError {
    #[error("network error: {0}")]
    Http(String),
    #[error("could not parse registrar response: {0}")]
    Parse(String),
    #[error("{school} blocked the request: {reason}")]
    Blocked { school: SchoolId, reason: String },
    #[error("not found: {0}")]
    NotFound(String),
}

pub type Result<T> = std::result::Result<T, RegistrarError>;
