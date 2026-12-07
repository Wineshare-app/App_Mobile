export interface UserAccount {
  email?: string;
  firstname?: string;
  lastname?: string;
  pseudo?: string;
  userType?: string;
  createdAt?: Date;
  userData?: {
    city?: string;
    vipPoints?: number;
    postCount?: number;
    wineCount?: number;
    establishmentCount?: number;
    friendCount?: number;
    followerCount?: number;
    followingCount?: number;
  };
}
