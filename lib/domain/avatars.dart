class AvatarArt {
  const AvatarArt(this.id, this.label);

  final String id;
  final String label;

  String get asset => 'assets/avatars/$id.png';

  static const google = 'google';
  static const initial = 'initial';

  static const all = [
    AvatarArt('cat_face', 'Cat'),
    AvatarArt('fox', 'Fox'),
    AvatarArt('panda', 'Panda'),
    AvatarArt('dog_face', 'Dog'),
    AvatarArt('bear', 'Bear'),
    AvatarArt('koala', 'Koala'),
    AvatarArt('frog', 'Frog'),
    AvatarArt('unicorn', 'Unicorn'),
    AvatarArt('tiger_face', 'Tiger'),
    AvatarArt('rabbit_face', 'Rabbit'),
    AvatarArt('hamster', 'Hamster'),
    AvatarArt('mouse_face', 'Mouse'),
    AvatarArt('monkey_face', 'Monkey'),
    AvatarArt('penguin', 'Penguin'),
    AvatarArt('owl', 'Owl'),
    AvatarArt('alien', 'Alien'),
    AvatarArt('robot', 'Robot'),
    AvatarArt('ghost', 'Ghost'),
    AvatarArt('smiling_face_with_sunglasses', 'Cool'),
    AvatarArt('popcorn', 'Popcorn'),
  ];

  static AvatarArt? byId(String id) {
    for (final a in all) {
      if (a.id == id) return a;
    }
    return null;
  }
}
