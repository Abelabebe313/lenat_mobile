import 'package:flutter/material.dart';
import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:lenat_mobile/models/feed_model.dart';
import 'package:lenat_mobile/services/graphql_service.dart';
import 'dart:math' as math;

class HomeViewModel extends ChangeNotifier {
  List blogs = [];
  FeedPostModel? randomHighlightPost;
  bool isLoadingHighlight = false;
  String? highlightError; // Track error state

  String getBlogsQuery = r'''
    query GetBlogs {
      blog_posts(where: { title: { _is_null: false } }) {
        id
        title
        content
        created_at
        media {
          url
        }
      }
    }
  ''';

  String getRandomHighlightQuery = r'''
    query GetRandomHighlight {
      feed_get_random_posts(where: {category: {_is_null: false}}, limit: 10) {
        id
        user_id
        is_bookmarked
        is_liked
        description
        state
        media_id
        created_at
        updated_at
        category
        media {
          id
          owner_id
          url
          file_name
          created_at
          blur_hash
        }
      }
    }
  ''';

  // Alternative query using regular feed_posts with random offset
  String getAlternativeRandomQuery = '''
    query GetAlternativeRandom(\$offset: Int!) {
      feed_posts(where: {category: {_is_null: false}}, limit: 1, offset: \$offset) {
        id
        user_id
        is_bookmarked
        is_liked
        description
        state
        media_id
        created_at
        updated_at
        category
        media {
          id
          owner_id
          url
          file_name
          created_at
          blur_hash
        }
      }
    }
  ''';

  void getBlogs(BuildContext context) async {
    final client = GraphQLProvider.of(context).value;

    final result = await client.query(
      QueryOptions(document: gql(getBlogsQuery)),
    );

    if (result.hasException) {
      print(result.exception.toString());
    } else {
      print(result.data);
      // Or use setState to store and display appointments
      var blogsUnfiltered = result.data!["blog_posts"];
      blogs = result.data!["blog_posts"];
      print(blogsUnfiltered.length);

      // blogs = blogsUnfiltered.map((eachBlog) => eachBlog["title"] != Null);
      print(blogs.length);
      notifyListeners();
    }
  }

  void getRandomHighlight(BuildContext context) async {
    print('getRandomHighlight called, isLoadingHighlight: $isLoadingHighlight');
    if (isLoadingHighlight) return;
    
    isLoadingHighlight = true;
    highlightError = null; // Clear previous error
    notifyListeners();
    print('Started fetching random highlight');

    try {
      // Use the same GraphQLService that works for marketplace
      // This ensures we use the correct endpoint (https://api.lenatmom.com/v1/graphql)
      print('Getting GraphQL client from GraphQLService...');
      final client = await GraphQLService.getUnauthenticatedClient();
      print('GraphQL client obtained from GraphQLService, executing query');
      
      final result = await client.query(
        QueryOptions(
          document: gql(getRandomHighlightQuery),
          fetchPolicy: FetchPolicy.networkOnly, // Prevent caching
        ),
      );

      print('═══════════════════════════════════════════════════════');
      print('🔍 HIGHLIGHT API RESPONSE DEBUG');
      print('═══════════════════════════════════════════════════════');
      
      if (result.hasException) {
        final errorMsg = result.exception.toString();
        print('❌ ERROR: $errorMsg');
        print('Exception details: ${result.exception}');
        print('GraphQL errors: ${result.exception?.graphqlErrors}');
        highlightError = 'Failed to load highlight. Please check your connection.';
        // Don't set randomHighlightPost to null here - keep previous value if available
        // This way if there's a temporary connection issue, we still show the last loaded post
      } else {
        highlightError = null; // Clear error on success
        print('✅ Query successful!');
        print('📦 Full result.data: ${result.data}');
        print('📦 result.data type: ${result.data.runtimeType}');
        
        if (result.data != null) {
          print('📋 result.data keys: ${result.data!.keys.toList()}');
        }
        
        // Check if data exists and has the expected structure
        if (result.data == null) {
          print('❌ result.data is NULL');
          // Don't return early - let finally block handle cleanup
        } else if (result.data!["feed_get_random_posts"] == null) {
          print('❌ feed_get_random_posts is NULL in response');
          print('Available keys in result.data: ${result.data!.keys.toList()}');
          print('Full result.data structure:');
          result.data!.forEach((key, value) {
            print('  - $key: ${value.runtimeType} = $value');
          });
        } else {
          final postsData = result.data!["feed_get_random_posts"];
          print('✅ feed_get_random_posts found!');
          print('📊 Posts data type: ${postsData.runtimeType}');
          print('📊 Posts data: $postsData');
          
          final List<dynamic> posts = postsData as List<dynamic>? ?? [];
          print('📊 Posts list length: ${posts.length}');
          
          if (posts.isNotEmpty) {
            print('📋 Printing all posts:');
            for (int i = 0; i < posts.length; i++) {
              print('  ──────────────────────────────────────');
              print('  Post $i:');
              print('    Type: ${posts[i].runtimeType}');
              print('    Data: ${posts[i]}');
              if (posts[i] is Map) {
                final postMap = posts[i] as Map;
                print('    Keys: ${postMap.keys.toList()}');
                postMap.forEach((key, value) {
                  print('      $key: ${value.runtimeType} = $value');
                });
              }
            }
            print('  ──────────────────────────────────────');
            // Randomly select a post from the available ones
            final random = math.Random();
            final randomIndex = random.nextInt(posts.length);
            final selectedPost = posts[randomIndex];
            
            print('🎲 Selected post at index $randomIndex from ${posts.length} available posts');
            print('📦 Selected post raw data: $selectedPost');
            print('📦 Selected post type: ${selectedPost.runtimeType}');
            
            try {
              // Ensure selectedPost is a Map and cast it properly
              if (selectedPost is! Map) {
                print('❌ Selected post is not a Map, cannot parse. Type: ${selectedPost.runtimeType}');
                // Skip parsing, let finally block handle cleanup
              } else {
                final postMap = Map<String, dynamic>.from(selectedPost);
                print('✅ Post is a Map, keys: ${postMap.keys.toList()}');
                
                // Parse media data properly
                Map<String, dynamic> mediaMap = {};
                if (postMap['media'] != null) {
                  print('📸 Media field exists, type: ${postMap['media'].runtimeType}');
                  if (postMap['media'] is Map) {
                    mediaMap = Map<String, dynamic>.from(postMap['media']);
                    print('✅ Media is a Map, keys: ${mediaMap.keys.toList()}');
                    print('   Media URL: ${mediaMap['url']}');
                    print('   Media ID: ${mediaMap['id']}');
                  } else {
                    print('❌ Media is not a Map, type: ${postMap['media'].runtimeType}');
                    print('   Media value: ${postMap['media']}');
                  }
                } else {
                  print('❌ Media is null in post data');
                }
                
                // Create a properly formatted post data for parsing
                final formattedPostData = {
                  'id': postMap['id']?.toString() ?? '',
                  'user_id': postMap['user_id']?.toString() ?? '',
                  'is_bookmarked': postMap['is_bookmarked'] ?? false,
                  'is_liked': postMap['is_liked'] ?? false,
                  'description': postMap['description']?.toString(),
                  'state': postMap['state']?.toString() ?? 'active',
                  'media_id': postMap['media_id']?.toString() ?? '',
                  'created_at': postMap['created_at']?.toString() ?? DateTime.now().toIso8601String(),
                  'updated_at': postMap['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
                  'category': postMap['category']?.toString() ?? 'general',
                  'media': mediaMap,
                };
                
                print('📝 Formatted post data for parsing:');
                formattedPostData.forEach((key, value) {
                  print('   $key: ${value.runtimeType} = $value');
                });
                
                print('🔄 Attempting to parse with FeedPostModel.fromJson...');
                randomHighlightPost = FeedPostModel.fromJson(formattedPostData);
                print('✅✅✅ Random highlight post set successfully! ✅✅✅');
                print('   📝 Description: ${randomHighlightPost?.description}');
                print('   🖼️  Media URL: ${randomHighlightPost?.media.url}');
                print('   🆔 Media ID: ${randomHighlightPost?.media.id}');
                print('   📁 Media FileName: ${randomHighlightPost?.media.fileName}');
              }
            } catch (parseError, stackTrace) {
              print('❌ Error parsing FeedPostModel: $parseError');
              print('Stack trace: $stackTrace');
              print('Post data structure: ${selectedPost.runtimeType}');
              
              // Fallback: create a simple object with available data
              try {
                if (selectedPost is! Map) {
                  print('Cannot create fallback - selectedPost is not a Map');
                  // Skip fallback creation
                } else {
                  final postData = Map<String, dynamic>.from(selectedPost);
                  
                  Map<String, dynamic> mediaData = {};
                  if (postData['media'] != null && postData['media'] is Map) {
                    mediaData = Map<String, dynamic>.from(postData['media']);
                  }
                  
                  // Create a minimal working object
                  randomHighlightPost = FeedPostModel(
                    id: postData['id']?.toString() ?? 'fallback_id',
                    userId: postData['user_id']?.toString() ?? 'fallback_user',
                    isBookmarked: postData['is_bookmarked'] as bool? ?? false,
                    isLiked: postData['is_liked'] as bool? ?? false,
                    description: postData['description']?.toString() ?? 'Weekly Highlight',
                    state: postData['state']?.toString() ?? 'active',
                    mediaId: postData['media_id']?.toString() ?? 'fallback_media',
                    createdAt: postData['created_at'] != null 
                        ? DateTime.tryParse(postData['created_at'].toString()) ?? DateTime.now()
                        : DateTime.now(),
                    updatedAt: postData['updated_at'] != null
                        ? DateTime.tryParse(postData['updated_at'].toString()) ?? DateTime.now()
                        : DateTime.now(),
                    category: postData['category']?.toString() ?? 'general',
                    media: Media(
                      id: mediaData['id']?.toString() ?? 'fallback_media_id',
                      ownerId: mediaData['owner_id']?.toString() ?? 'fallback_owner',
                      url: mediaData['url']?.toString() ?? '',
                      fileName: mediaData['file_name']?.toString() ?? 'fallback.jpg',
                      createdAt: mediaData['created_at'] != null
                          ? DateTime.tryParse(mediaData['created_at'].toString()) ?? DateTime.now()
                          : DateTime.now(),
                      blurHash: mediaData['blur_hash']?.toString() ?? '',
                    ),
                  );
                  print('✅ Fallback post created successfully');
                }
              } catch (fallbackError) {
                print('❌ Fallback creation also failed: $fallbackError');
                // Don't set to null - keep previous value if available
              }
            }
          } else {
            print('⚠️ No posts found in response (empty list)');
            // Don't set to null - keep previous value if available
          }
        }
      }
      
      print('═══════════════════════════════════════════════════════');
      print('🔍 END HIGHLIGHT API RESPONSE DEBUG');
      print('═══════════════════════════════════════════════════════');
    } catch (e) {
      print('Exception fetching random highlight: $e');
      highlightError = 'Connection error. Please try again.';
    } finally {
      isLoadingHighlight = false;
      print('=== FINAL STATE ===');
      print('isLoadingHighlight: $isLoadingHighlight');
      print('randomHighlightPost: ${randomHighlightPost != null ? "SET" : "NULL"}');
      if (randomHighlightPost != null) {
        print('  - Description: ${randomHighlightPost!.description}');
        print('  - Media URL: ${randomHighlightPost!.media.url}');
      }
      print('highlightError: $highlightError');
      print('Finished fetching, notifying listeners');
      notifyListeners();
      print('Listeners notified');
    }
  }

  void refreshRandomHighlight(BuildContext context) {
    print('refreshRandomHighlight called');
    randomHighlightPost = null;
    highlightError = null;
    print('randomHighlightPost cleared, calling getRandomHighlight');
    getRandomHighlight(context);
  }

  // Enhanced refresh method that forces new content
  void forceRefreshRandomHighlight(BuildContext context) async {
    print('forceRefreshRandomHighlight called');
    
    // Clear current content first
    randomHighlightPost = null;
    highlightError = null;
    isLoadingHighlight = false;
    notifyListeners();
    
    // Wait a bit to ensure UI updates
    await Future.delayed(Duration(milliseconds: 100));
    
    // Try the alternative method first for better randomness
    tryAlternativeRandomHighlight(context);
    
    // Wait a bit for the alternative method to complete
    await Future.delayed(Duration(milliseconds: 500));
    
    // If alternative method didn't work, fall back to original method
    if (randomHighlightPost == null) {
      print('Alternative method failed, trying original method');
      getRandomHighlight(context);
    }
  }

  // Test method to see what's available
  void testRandomHighlight(BuildContext context) async {
    print('=== TESTING RANDOM HIGHLIGHT ===');
    final client = GraphQLProvider.of(context).value;
    
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final result = await client.query(
        QueryOptions(
          document: gql(getRandomHighlightQuery),
          variables: {
            'timestamp': timestamp,
          },
        ),
      );
      
      print('Test query result: ${result.data}');
      if (result.data != null) {
        final posts = result.data!["feed_get_random_posts"];
        print('Test posts count: ${posts?.length ?? 0}');
        if (posts != null && posts.isNotEmpty) {
          print('=== ALL AVAILABLE POSTS ===');
          for (int i = 0; i < posts.length; i++) {
            final post = posts[i];
            print('Post $i: ID=${post['id']}, Description=${post['description']}, URL=${post['media']?['url']}');
          }
          print('=== END POSTS ===');
        }
      }
    } catch (e) {
      print('Test query error: $e');
    }
  }

  // Method to check if we have different posts
  void checkAvailablePosts(BuildContext context) async {
    print('=== CHECKING AVAILABLE POSTS ===');
    final client = GraphQLProvider.of(context).value;
    
    try {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final result = await client.query(
        QueryOptions(
          document: gql(getRandomHighlightQuery),
          variables: {
            'timestamp': timestamp,
          },
        ),
      );
      
      if (result.data != null) {
        final posts = result.data!["feed_get_random_posts"];
        print('Total posts available: ${posts?.length ?? 0}');
        
        if (posts != null && posts.isNotEmpty) {
          print('=== POST DETAILS ===');
          for (int i = 0; i < posts.length; i++) {
            final post = posts[i];
            final media = post['media'] as Map<String, dynamic>?;
            print('Post $i:');
            print('  ID: ${post['id']}');
            print('  Description: ${post['description']}');
            print('  Category: ${post['category']}');
            print('  Media URL: ${media?['url']}');
            print('  ---');
          }
        }
      }
    } catch (e) {
      print('Check posts error: $e');
    }
  }

  // Try alternative method to get different content
  void tryAlternativeRandomHighlight(BuildContext context) async {
    print('=== TRYING ALTERNATIVE RANDOM METHOD ===');
    final client = await GraphQLService.getUnauthenticatedClient();
    
    try {
      // First get total count
      final countResult = await client.query(
        QueryOptions(
          document: gql('''
            query GetPostCount {
              feed_posts_aggregate(where: {category: {_is_null: false}}) {
                aggregate {
                  count
                }
              }
            }
          '''),
        ),
      );
      
      int totalPosts = 0;
      if (countResult.data != null) {
        totalPosts = countResult.data!["feed_posts_aggregate"]["aggregate"]["count"] ?? 0;
        print('Total posts in database: $totalPosts');
      }
      
      if (totalPosts > 0) {
        // Generate random offset
        final random = math.Random();
        final randomOffset = random.nextInt(totalPosts);
        print('Using random offset: $randomOffset from $totalPosts total posts');
        
        final result = await client.query(
          QueryOptions(
            document: gql('''
              query GetRandomPost(\$offset: Int!) {
                feed_posts(where: {category: {_is_null: false}}, limit: 1, offset: \$offset) {
                  id
                  user_id
                  is_bookmarked
                  is_liked
                  description
                  state
                  media_id
                  created_at
                  updated_at
                  category
                  media {
                    id
                    owner_id
                    url
                    file_name
                    created_at
                    blur_hash
                  }
                }
              }
            '''),
            variables: {
              'offset': randomOffset,
            },
          ),
        );
        
        if (result.data != null) {
          final posts = result.data!["feed_posts"];
          if (posts.isNotEmpty) {
            print('Alternative method got post: ${posts.first}');
            try {
              randomHighlightPost = FeedPostModel.fromJson(posts.first);
              print('Alternative random highlight post set: ${randomHighlightPost?.description}');
              notifyListeners();
            } catch (e) {
              print('Alternative method parsing error: $e');
            }
          }
        }
      }
    } catch (e) {
      print('Alternative method error: $e');
    }
  }
}
