use reqwest;
use sha2::{Digest, Sha256};
use std::fs::File;
use std::io::{self, Write};
use std::path::Path;

#[flutter_rust_bridge::frb(sync)]
pub fn init_app() {
    flutter_rust_bridge::setup_default_user_utils();
}

pub struct UpdateManifest {
    pub version: String,
    pub download_url: String,
    pub checksum: String,
    pub update_type: String, // "apk" or "rfw"
}

pub async fn check_for_updates(manifest_url: String) -> Option<UpdateManifest> {
    // In a real app, parse this from the fetched JSON
    // let resp = reqwest::get(&manifest_url).await.ok()?.json::<UpdateManifest>().await.ok()?;
    
    // For demonstration, we return a mock manifest
    Some(UpdateManifest {
        version: "v1.1.0".to_string(),
        download_url: "https://my-bucket.r2.dev/update.apk".to_string(),
        checksum: "mock_sha256_checksum".to_string(),
        update_type: "apk".to_string(),
    })
}

pub async fn download_and_verify_update(
    url: String,
    expected_checksum: String,
    save_path: String,
) -> Result<String, String> {
    // 1. Download
    /*
    let response = reqwest::get(&url)
        .await
        .map_err(|e| format!("Network error: {}", e))?;
    let bytes = response
        .bytes()
        .await
        .map_err(|e| format!("Failed to read bytes: {}", e))?;

    // 2. Verify
    let mut hasher = Sha256::new();
    hasher.update(&bytes);
    let result = hasher.finalize();
    let hash_hex = format!("{:x}", result);

    if hash_hex != expected_checksum {
        return Err("Checksum mismatch! The file might be corrupted or compromised.".to_string());
    }

    // 3. Save
    let mut file = File::create(&save_path).map_err(|e| e.to_string())?;
    file.write_all(&bytes).map_err(|e| e.to_string())?;
    */

    // For demonstration, just return the path
    Ok(save_path)
}
