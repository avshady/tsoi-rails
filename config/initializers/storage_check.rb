# Award nomination uploads live under STORAGE_ROOT (a Railway volume in production).
# Log at boot whether that folder is writable and has kept its contents across
# deploys, so a missing or read-only volume shows up in the deploy logs.
Rails.application.config.after_initialize do
  next unless Rails.env.production?

  root = ENV["STORAGE_ROOT"]
  if root.blank?
    Rails.logger.error("[storage] STORAGE_ROOT is not set: uploaded files will be lost on the next deploy")
    next
  end

  begin
    marker = File.join(root, ".volume-created-at")
    if File.exist?(marker)
      Rails.logger.info("[storage] #{root} is persistent (volume marker from #{File.read(marker).strip})")
    else
      File.write(marker, Time.now.utc.iso8601)
      Rails.logger.info("[storage] #{root} is writable; created volume marker")
    end
    probe = File.join(root, ".write-check")
    File.write(probe, "ok")
    File.delete(probe)
  rescue SystemCallError => e
    Rails.logger.error("[storage] cannot write uploads to #{root}: #{e.message}")
  end
end
