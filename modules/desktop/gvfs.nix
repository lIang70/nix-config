{
  # GVfs provides the `trash:///` service used by Luciole's Trash sidebar, plus
  # the GIO backends for remote locations. The package alone is not enough:
  # the session services must be enabled here so `gvfsd-trash` is running.
  services.gvfs.enable = true;
}
