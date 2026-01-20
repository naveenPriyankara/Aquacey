class SignupData {

  String name;
  String address;
  int contactnumber;
  int accountnumber;

  SignupData(this.accountnumber, this.address, this.contactnumber, this.name);

  static toMap (SignupData note){
    return{
      "name": note.name,
      "address": note.address,
      "contactnumber": note.contactnumber,
      "accountnumber": note.accountnumber,
    };
  }

  factory SignupData.fromMap(Map<String, dynamic> map) {
    return SignupData(
      map["accountnumber"],
      map["address"],
      map["contactnumber"],
      map["name"],
    );
  }
}




class ProfileDetailsPage {
  String name;
  String address;
  int contactnumber;
  int accountnumber;
  String profileImageUrl;

  ProfileDetailsPage(this.accountnumber, this.address, this.contactnumber, this.name, this.profileImageUrl);

  static toMap (ProfileDetailsPage note){
    return{
      "name": note.name,
      "address": note.address,
      "e": note.contactnumber,
      "accountnumber": note.accountnumber,
      "profileImageUrl": note.profileImageUrl,
    };
  }

  factory ProfileDetailsPage.fromMap(Map<String, dynamic> map) {
    return ProfileDetailsPage(
      map["accountnumber"],
      map["address"],
      map["contactnumber"],
      map["name"],
      map["profileImageUrl"],
    );
  }
}



class AddProductPage {
  String name;
  double retailPrice;
  double wholesalePrice;
  String bio;
  bool isAvailable;
  String region;
  String imageUrl;
  String sellerId;

  AddProductPage(this.name, this.retailPrice, this.wholesalePrice, this.bio, this.isAvailable, this.region, this.imageUrl, this.sellerId, {required Map product});

  static toMap (AddProductPage note){
    return{
      "name": note.name,
      "retailPrice": note.retailPrice,
      "wholesalePrice": note.wholesalePrice,
      "bio": note.bio,
      "isAvailable": note.isAvailable,
      "region": note.region,
      "imageUrl": note.imageUrl,
      "sellerId": note.sellerId,
    };
  }

  factory AddProductPage.fromMap(Map<String, dynamic> map) {
    return AddProductPage(
      map["name"],
      map["retailPrice"],
      map["wholesalePrice"],
      map["bio"],
      map["isAvailable"],
      map["region"],
      map["imageUrl"],
      map["sellerId"], product: {},
    );
  }
}