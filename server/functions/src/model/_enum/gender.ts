/**
 * This is a part of the skeleton.
 * DO NOT MODIFY THIS FILE!
 */
enum GenderEnum {
  men = "men",
  women = "women",
  other = "other",
}

type GenderNullable = GenderEnum | undefined | null;

export { GenderEnum, GenderNullable };
