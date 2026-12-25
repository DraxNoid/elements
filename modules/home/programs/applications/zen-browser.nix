{
  self,
  inputs,
  lib,
  config,
  pkgs,
  ...
}:
{
  imports = [
    self.inputs.zen-browser.homeModules.beta
  ];

  options.elements = {
    zen-browser.enable = lib.mkEnableOption "enables zen browser";
    zen-browser.systemDns = lib.mkEnableOption "use the system resolver (e.g. AdGuard on hydrogen) instead of Zen's own DoH to Quad9";
  };

  config = lib.mkIf config.elements.zen-browser.enable {
    programs.zen-browser = {
      enable = true;
      setAsDefaultBrowser = true;
      policies =
        let
          mkLockedAttrs = builtins.mapAttrs (
            _: value: {
              Value = value;
              Status = "locked";
            }
          );

          mkPluginUrl = id: "https://addons.mozilla.org/firefox/downloads/latest/${id}/latest.xpi";

          mkExtensionEntry =
            {
              id,
              pinned ? false,
            }:
            let
              base = {
                install_url = mkPluginUrl id;
                installation_mode = "force_installed";
              };
            in
            if pinned then base // { default_area = "navbar"; } else base;

          mkExtensionSettings = builtins.mapAttrs (
            _: entry: if builtins.isAttrs entry then entry else mkExtensionEntry { id = entry; }
          );
        in
        {
          AutofillAddressEnabled = true;
          AutofillCreditCardEnabled = false;
          DisableAppUpdate = true;
          DisableFeedbackCommands = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          DisableTelemetry = true;
          DontCheckDefaultBrowser = true;
          OfferToSaveLogins = false;
          EnableTrackingProtection = {
            Value = true;
            Locked = true;
            Cryptomining = true;
            Fingerprinting = true;
          };
          SanitizeOnShutdown = {
            Cache = true;
            Cookies = false;
            FormData = true;
            History = true;
            Sessions = false;
            OfflineApps = false;
            Locked = true;
          };
          DNSOverHTTPS = {
            Enabled = !config.elements.zen-browser.systemDns;
            ProviderURL = "https://dns.quad9.net/dns-query";
            # Firefox applies Fallback = false (strict DoH, trr.mode 3) even when
            # Enabled is false, so only set it when Zen's own DoH is on.
            Fallback = config.elements.zen-browser.systemDns;
            Locked = true;
            # Clan machine names and mDNS still go through the system resolver.
            ExcludedDomains = [
              "elements.internal"
              "local"
            ];
          };
          ExtensionSettings = mkExtensionSettings {
            "{446900e4-71c2-419f-a6a7-df9c091e268b}" = mkExtensionEntry {
              id = "bitwarden-password-manager";
              pinned = true;
            };
            "uBlock0@raymondhill.net" = "ublock-origin";
            "{d7742d87-e61d-4b78-b8a1-b469842139fa}" = "vimium";
          };
          Preferences = mkLockedAttrs {
            "browser.aboutConfig.showWarning" = false;
            # Use the desktop's file picker (yazi, via the portal), not GTK's own.
            "widget.use-xdg-desktop-portal.file-picker" = 1;
            "browser.tabs.warnOnClose" = false;
            "media.videocontrols.picture-in-picture.video-toggle.enabled" = true;
            "browser.tabs.hoverPreview.enabled" = true;
            "browser.newtabpage.activity-stream.feeds.topsites" = false;
            "browser.topsites.contile.enabled" = false;
            "privacy.resistFingerprinting" = true;
            "privacy.resistFingerprinting.randomization.canvas.use_siphash" = true;
            "privacy.resistFingerprinting.randomization.daily_reset.enabled" = true;
            "privacy.resistFingerprinting.randomization.daily_reset.private.enabled" = true;
            "privacy.resistFingerprinting.block_mozAddonManager" = true;
            "privacy.spoof_english" = 1;
            "network.cookie.cookieBehavior" = 5;
            "dom.battery.enabled" = false;
            "gfx.webrender.all" = true;
            "network.http.http3.enabled" = true;
            "network.socket.ip_addr_any.disabled" = true;
            # Keep WebRTC (video calls) working without leaking the local IP.
            "media.peerconnection.ice.default_address_only" = true;
            "media.peerconnection.ice.no_host" = true;
          };
        };
    };
  };
}
