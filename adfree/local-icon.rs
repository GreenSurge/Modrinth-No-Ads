
/// Uses `branding/taskbar.ico` from the app's data folder as the window's icon,
/// if this PC has one (see adfree/local-look.ps1). None ships with the build.
#[cfg(windows)]
fn use_local_icon<R: Runtime>(window: &tauri::Window<R>) {
    use std::os::windows::ffi::OsStrExt;
    use windows::Win32::Foundation::{LPARAM, WPARAM};
    use windows::Win32::UI::WindowsAndMessaging::{
        GetSystemMetrics, ICON_BIG, ICON_SMALL, IMAGE_ICON, LR_LOADFROMFILE,
        LoadImageW, SM_CXICON, SM_CXSMICON, SendMessageW, WM_SETICON,
    };
    use windows_core::PCWSTR;

    let (Ok(dir), Ok(hwnd)) = (window.path().app_data_dir(), window.hwnd())
    else {
        return;
    };
    let path = dir.join("branding").join("taskbar.ico");
    if !path.is_file() {
        return;
    }
    let wide: Vec<u16> =
        path.as_os_str().encode_wide().chain(Some(0)).collect();

    for (kind, metric) in [(ICON_BIG, SM_CXICON), (ICON_SMALL, SM_CXSMICON)] {
        // Twice the base size stays sharp on scaled displays.
        let size = unsafe { GetSystemMetrics(metric) } * 2;
        let icon = unsafe {
            LoadImageW(
                None,
                PCWSTR(wide.as_ptr()),
                IMAGE_ICON,
                size,
                size,
                LR_LOADFROMFILE,
            )
        };
        match icon {
            Ok(icon) => unsafe {
                SendMessageW(
                    hwnd,
                    WM_SETICON,
                    Some(WPARAM(kind as usize)),
                    Some(LPARAM(icon.0 as isize)),
                );
            },
            Err(error) => {
                tracing::warn!(?error, "Failed to load the local window icon");
            }
        }
    }
}
