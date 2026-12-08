use std::path::PathBuf;

/// First command-line argument that points at an existing .pdf file.
/// Windows passes the file path here when a PDF is opened with Lite PDF Reader and Editor.
fn launch_path() -> Option<PathBuf> {
    std::env::args().skip(1).map(PathBuf::from).find(|p| {
        p.is_file()
            && p.extension()
                .map(|e| e.eq_ignore_ascii_case("pdf"))
                .unwrap_or(false)
    })
}

#[tauri::command]
fn launch_file_name() -> Option<String> {
    launch_path().and_then(|p| p.file_name().map(|n| n.to_string_lossy().into_owned()))
}

#[tauri::command]
fn launch_file_bytes() -> Result<tauri::ipc::Response, String> {
    let path = launch_path().ok_or_else(|| "no file was passed to the app".to_string())?;
    let bytes = std::fs::read(path).map_err(|e| e.to_string())?;
    Ok(tauri::ipc::Response::new(bytes))
}

pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_dialog::init())
        .plugin(tauri_plugin_fs::init())
        .invoke_handler(tauri::generate_handler![
            launch_file_name,
            launch_file_bytes
        ])
        .run(tauri::generate_context!())
        .expect("error while running Lite PDF Reader and Editor");
}
