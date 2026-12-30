# The bedroom's lights in Home Assistant (devices from ../../modules/nixos/services/home-assistant.nix).
#
# The Eket lamp hangs off a GRILLPLATS plug, which Home Assistant sees as a
# switch rather than a light, so "turn off the lights" misses it. The group
# below holds all three, so the app shows one toggle for the whole room, and
# the BILRESA switch drives that group: press 1 for on, 2 for off, hold 1 to
# brighten and 2 to dim the two lamps.
{ ... }:
let
  group = "group.bedroom_lights";

  # A BILRESA button press (Matter event entity; it changes state on every press).
  pressed = button: {
    trigger = "state";
    entity_id = "event.bedroom_switch_button_${toString button}";
    # A press always sets a new timestamp state; skip coming back online.
    not_from = [ "unavailable" ];
    not_to = [ "unavailable" ];
  };
  isShortPress = {
    condition = "template";
    value_template = "{{ trigger.to_state.attributes.event_type == 'multi_press_1' }}";
  };

  # The two lamps (the Eket plug can't dim).
  dimmable = [
    "light.bedroom_desk_lamp"
    "light.bedroom_kajplats_gu10_cws_575lm"
  ];

  # Holding a button steps both lamps' brightness until it is let go
  # (long_release), at most ~8 s.
  dimWhileHeld = button: step: {
    id = "bedroom_switch_hold_${toString button}";
    alias = "Bedroom switch: hold to ${if step > 0 then "brighten" else "dim"}";
    description =
      "Holding BILRESA button ${toString button} "
      + (if step > 0 then "brightens the lamps." else "dims the lamps; dimmed all the way they turn off.");
    mode = "restart";
    triggers = [ (pressed button) ];
    conditions = [
      {
        condition = "template";
        value_template = "{{ trigger.to_state.attributes.event_type == 'long_press' }}";
      }
    ];
    actions = [
      {
        repeat = {
          while = [
            {
              condition = "template";
              value_template = "{{ is_state_attr('event.bedroom_switch_button_${toString button}', 'event_type', 'long_press') }}";
            }
            {
              condition = "template";
              value_template = "{{ repeat.index <= 20 }}";
            }
          ];
          sequence = [
            {
              action = "light.turn_on";
              target.entity_id = dimmable;
              data = {
                brightness_step_pct = step;
                transition = 0.4;
              };
            }
            { delay.milliseconds = 400; }
          ];
        };
      }
    ];
  };
in
{
  services.home-assistant.config = {
    group.bedroom_lights = {
      name = "Bedroom lights";
      icon = "mdi:lightbulb-group";
      entities = [
        "light.bedroom_desk_lamp"
        "light.bedroom_kajplats_gu10_cws_575lm" # Blue floor lamp
        "switch.bedroom_eket_lamp" # Eket lamp, on the GRILLPLATS plug
      ];
    };

    # The living room's LSC Smart Connect lights (Tuya cloud, via Smart Life).
    # All three are lights, so a light group: one toggle plus a shared
    # brightness slider.
    light = [
      {
        platform = "group";
        name = "Living room lights";
        unique_id = "living_room_lights";
        entities = [
          "light.living_room_lsc_smart_gls_a60"
          "light.living_room_lsc_smart_gls_a60_2"
          "light.living_room_st64_rgbw"
        ];
      }
    ];

    # Next to the UI's automations.yaml ("automation ui"); these show up in the
    # UI too, read-only.
    "automation nix" = [
      {
        id = "bedroom_switch_on";
        alias = "Bedroom switch: lights on";
        description = "BILRESA button 1 turns on both lamps and the Eket plug.";
        mode = "single";
        triggers = [ (pressed 1) ];
        conditions = [ isShortPress ];
        actions = [
          {
            action = "homeassistant.turn_on";
            target.entity_id = group;
          }
        ];
      }
      {
        id = "bedroom_switch_off";
        alias = "Bedroom switch: lights off";
        description = "BILRESA button 2 turns off both lamps and the Eket plug.";
        mode = "single";
        triggers = [ (pressed 2) ];
        conditions = [ isShortPress ];
        actions = [
          {
            action = "homeassistant.turn_off";
            target.entity_id = group;
          }
        ];
      }
      (dimWhileHeld 1 10)
      (dimWhileHeld 2 (-10))
    ];
  };
}
