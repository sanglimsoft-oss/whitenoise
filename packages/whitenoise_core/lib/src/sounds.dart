/// The groups sounds are listed in.
enum SoundGroup { basic, rain, water, night, travel }

/// A sound that is synthesized in the app; there are no recordings.
enum Sound {
  white(SoundGroup.basic),
  pink(SoundGroup.basic),
  brown(SoundGroup.basic),
  heavyRain(SoundGroup.basic),
  waves(SoundGroup.basic),
  fan(SoundGroup.basic, stereo: false),
  campfire(SoundGroup.basic, stereo: false),
  forestNight(SoundGroup.basic, stereo: false),
  drizzle(SoundGroup.rain),
  tentRain(SoundGroup.rain),
  thunderRain(SoundGroup.rain, stereo: false),
  stream(SoundGroup.water),
  waterfall(SoundGroup.water),
  underwater(SoundGroup.water),
  wind(SoundGroup.water),
  crickets(SoundGroup.night, stereo: false),
  purr(SoundGroup.night, stereo: false),
  clock(SoundGroup.night, stereo: false),
  airplane(SoundGroup.travel),
  train(SoundGroup.travel, stereo: false);

  const Sound(this.group, {this.stereo = true});

  /// List section of this sound.
  final SoundGroup group;

  /// Whether the right ear may hear a shifted part of the loop. Only for
  /// diffuse material; rhythms and single events would be heard twice.
  final bool stereo;

  /// The sound called [id], or null.
  static Sound? byId(String? id) {
    for (final sound in values) {
      if (sound.name == id) return sound;
    }
    return null;
  }
}
