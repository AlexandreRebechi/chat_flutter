


import 'dart:io';
import 'package:chat_flutter_2025/text_composer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';

import 'chat_message.dart';


/*enum  UploadType{
  string,
  file,
  unit8List,
  clear,
}*/

class ChatScreen extends StatefulWidget {
  const  ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {

   final GoogleSignIn _googleSignIn = GoogleSignIn();

   final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

   User? _currentUser;
   bool _isLoading = false;


   @override
   void initState() {

     FirebaseAuth.instance.authStateChanges().listen((user){
       setState(() {
         _currentUser = user;
       });

     });

   }

   Future<User?> _getUser() async{
     if(_currentUser != null) {
       return _currentUser;
     }

    try {
      final GoogleSignInAccount? googleSignInAccount =  await _googleSignIn.signIn();
      final GoogleSignInAuthentication googleSignInAuthentication =
          await googleSignInAccount!.authentication;


      final AuthCredential _credential = GoogleAuthProvider.credential(
        idToken: googleSignInAuthentication.idToken,
        accessToken: googleSignInAuthentication.accessToken,
      );
      final UserCredential authResult =
          await FirebaseAuth.instance.signInWithCredential(_credential);


      final User? firebaseAuth = authResult.user;

      return firebaseAuth;


    }catch(error){
       print(error);
       return null;
    }
  }

  Future<void> _sendMessage({String? text,  XFile? imgFile}) async{

    final User? user = await _getUser();

    if(user == null){
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Não foi possivel fazer o login. Tente novamente!"),
              backgroundColor: Colors.red,
          ),
      );


    }

    Map<String, dynamic> data = {
      "uid": user?.uid,
      "senderName": user?.displayName,
      "senderPhotoURL": user?.photoURL,
      "time": Timestamp.now(),
    };


    if(imgFile != null){
     await Firebase.initializeApp();
     UploadTask task = FirebaseStorage.instance.ref().child('imgChat').child(
         user!.uid + DateTime.now().millisecondsSinceEpoch.toString()
     ).putData(await imgFile.readAsBytes());

     TaskSnapshot taskSnapshot = await task;
     String url = await taskSnapshot.ref.getDownloadURL();
     data['imgURl'] = url;
     setState(() {
       _isLoading = false;
     });

    }

   if(text != null) data['text'] = text;
    await Firebase.initializeApp().whenComplete(() {
       FirebaseFirestore.instance.collection('messagesChat').add(data);
    });

  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Text(
          _currentUser != null ? "Ola ${_currentUser!.displayName}" : "Chat App",
          style: TextStyle(color: Colors.white),

        ),
        centerTitle: true,
        backgroundColor: Colors.lightBlue,
        elevation: 0,
        actions: <Widget>[
          _currentUser != null ? IconButton(
            icon: Icon(Icons.exit_to_app,
              color: Colors.white,

            ),
            onPressed: (){
              FirebaseAuth.instance.signOut();
              _googleSignIn.signOut();
              ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text("Voce saiu com sucesso"),


                  ),
              );
            },
          ) : Container()
        ],
      ),
      body: Column(
        children: [
          Expanded(
              child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('messagesChat').orderBy('time').snapshots(),
                  builder: (context, snapshot){
                    switch(snapshot.connectionState){
                      case ConnectionState.none:
                      case ConnectionState.waiting:
                        return Center(
                          child: CircularProgressIndicator(),
                        );
                      default:
                       List<DocumentSnapshot> documents =
                           snapshot.data!.docs.reversed.toList();

                       return ListView.builder(
                           itemBuilder: (context, index){
                             return ListTile(
                               title: ChatMessage(
                                   data: documents[index].data() as Map<String, dynamic>,
                                   mine: documents[index].get('uid') == _currentUser?.uid,
                               ),
                             );
                           },
                           itemCount: documents.length,
                           reverse: true,
                       );
                    }

                  }
              ),
          ),
          _isLoading ? LinearProgressIndicator() : Container(),
          TextComposer(_sendMessage as Function({String? text,  XFile? imgFile})),
        ],
      ),
    );
  }
}



