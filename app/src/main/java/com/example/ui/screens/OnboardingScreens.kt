package com.example.ui.screens

import android.content.Intent
import android.net.Uri
import androidx.compose.animation.*
import androidx.compose.foundation.*
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.*
import androidx.compose.material.icons.outlined.BookmarkBorder
import androidx.compose.material3.*
import androidx.compose.material3.TabRowDefaults.tabIndicatorOffset
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import com.google.android.gms.auth.api.signin.GoogleSignIn
import com.google.android.gms.auth.api.signin.GoogleSignInOptions
import com.google.android.gms.common.api.ApiException
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.auth.GoogleAuthProvider
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.res.painterResource
import androidx.compose.foundation.Image
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import coil.compose.AsyncImage
import coil.request.ImageRequest
import com.example.R
import com.example.data.local.Business
import com.example.data.localization.AppLanguage
import com.example.data.localization.LanguageManager
import com.example.ui.onboarding.DaySchedule
import com.example.ui.onboarding.OnboardingStep
import com.example.ui.onboarding.OnboardingViewModel
import com.example.ui.onboarding.UserRole
import com.example.ui.theme.*

import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.launch

// ==========================================
// CENTRAL NAVIGATOR & THEME INTEGRATED ENTRY
// ==========================================
@Composable
fun OnboardingNavigator(viewModel: OnboardingViewModel) {
    val currentStep = viewModel.currentStep

    AnimatedContent(
        targetState = currentStep,
        transitionSpec = {
            slideInHorizontally { width -> width } + fadeIn() togetherWith
                    slideOutHorizontally { width -> -width } + fadeOut()
        },
        label = "onboarding_navigation_flow"
    ) { targetStep ->
        when (targetStep) {
            is OnboardingStep.Welcome -> {
                WelcomeScreen(
                    viewModel = viewModel,
                    onGetStarted = { viewModel.navigateTo(OnboardingStep.SignIn) },
                    onDemoPass = { viewModel.navigateTo(OnboardingStep.SignIn) }
                )
            }
            is OnboardingStep.SignIn -> {
                SignInScreen(
                    viewModel = viewModel,
                    onSignInSuccess = { viewModel.navigateTo(OnboardingStep.HomePage) }
                )
            }
            is OnboardingStep.HomePage -> {
                HomePageScreen(viewModel = viewModel)
            }
            is OnboardingStep.Dashboard -> {
                DashboardScreen(viewModel = viewModel)
            }
            is OnboardingStep.ShopManagement -> {
                ShopManagementScreen(viewModel = viewModel)
            }
            is OnboardingStep.ReviewManagement -> {
                ReviewManagementScreen(viewModel = viewModel)
            }
            is OnboardingStep.AddShop -> {
                AddShopScreen(viewModel = viewModel)
            }
            is OnboardingStep.BusinessHours -> {
                BusinessHoursScreen(viewModel = viewModel)
            }
            is OnboardingStep.SavedSpots -> {
                SavedSpotsScreen(viewModel = viewModel)
            }
            is OnboardingStep.BusinessDetails -> {
                BusinessDetailsScreen(viewModel = viewModel)
            }
        }
    }
}

// ==========================================
// GLOBAL HEADER COMPONENT
// ==========================================
// WELCOME HUB SCREEN
// ==========================================
@Composable
fun WelcomeScreen(
    viewModel: OnboardingViewModel,
    onGetStarted: () -> Unit,
    onDemoPass: () -> Unit
) {
    Box(modifier = Modifier.fillMaxSize()) {
        // 1. Background image (full screen)
        Image(
            painter = painterResource(id = R.drawable.ethiopia_landscape_1781243409131), 
            contentDescription = "Background setup",
            modifier = Modifier.fillMaxSize(),
            contentScale = ContentScale.Crop
        )

        // Gradient overlay to make text readable especially at bottom
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(
                    Brush.verticalGradient(
                        colors = listOf(
                            Color.Black.copy(alpha = 0.2f),
                            Color.Black.copy(alpha = 0.6f),
                            Color.Black.copy(alpha = 0.9f)
                        ),
                        startY = 0f,
                        endY = Float.POSITIVE_INFINITY
                    )
                )
        )

        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 24.dp)
                .padding(top = 48.dp, bottom = 32.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            // Top text
            Text(
                text = "Ethio-spots",
                style = MaterialTheme.typography.displaySmall.copy(
                    fontWeight = FontWeight.Light,
                    letterSpacing = 2.sp,
                    color = Color.White.copy(alpha = 0.85f)
                ),
                textAlign = TextAlign.Center
            )

            // Bottom section
            Column(
                horizontalAlignment = Alignment.Start,
                modifier = Modifier.fillMaxWidth()
            ) {
                Text(
                    text = "Discover the Heart of\nEthiopia",
                    style = MaterialTheme.typography.headlineLarge.copy(
                        fontWeight = FontWeight.Bold,
                        color = Color.White,
                        lineHeight = 40.sp,
                    )
                )

                Spacer(modifier = Modifier.height(12.dp))

                Text(
                    text = "Experience authentic culture, hidden gems, and local treasures at your fingertips.",
                    style = MaterialTheme.typography.bodyLarge.copy(
                        color = Color.White.copy(alpha = 0.8f),
                        lineHeight = 24.sp
                    )
                )

                Spacer(modifier = Modifier.height(32.dp))

                Button(
                    onClick = onGetStarted,
                    colors = ButtonDefaults.buttonColors(
                        containerColor = Color(0xFF135B43),
                        contentColor = Color.White
                    ),
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(56.dp)
                ) {
                    Row(
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.Center
                    ) {
                        Text(
                            text = "Get Started",
                            fontWeight = FontWeight.Medium,
                            fontSize = 18.sp
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowForward,
                            contentDescription = "Forward"
                        )
                    }
                }

            }
        }
    }
}



@Composable
fun SignInScreen(
    viewModel: OnboardingViewModel,
    onSignInSuccess: () -> Unit
) {
    var email by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var passwordVisible by remember { mutableStateOf(false) }

    Box(modifier = Modifier.fillMaxSize()) {
        // 1. Background image (full screen)
        Image(
            painter = painterResource(id = R.drawable.ethiopia_landscape_1781243409131), 
            contentDescription = "Background",
            modifier = Modifier.fillMaxSize(),
            contentScale = ContentScale.Crop,
            colorFilter = androidx.compose.ui.graphics.ColorFilter.tint(Color.Black.copy(alpha = 0.5f), androidx.compose.ui.graphics.BlendMode.SrcOver)
        )

        // Gradient overlay
        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(Color.Black.copy(alpha = 0.4f))
        )

        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 24.dp)
                .padding(top = 48.dp, bottom = 32.dp),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            // Brand Wordmark
            Text(
                text = "Ethio-spots",
                style = MaterialTheme.typography.displaySmall.copy(
                    fontWeight = FontWeight.Bold,
                    color = Color(0xFF95D3BA),
                    letterSpacing = (-1).sp
                ),
                textAlign = TextAlign.Center
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                text = "HERITAGE & DISCOVERY",
                style = MaterialTheme.typography.labelMedium.copy(
                    fontWeight = FontWeight.SemiBold,
                    color = Color.White.copy(alpha = 0.8f),
                    letterSpacing = 2.sp
                ),
                textAlign = TextAlign.Center
            )
            
            Spacer(modifier = Modifier.height(40.dp))

            // Sign-In Form Panel (Glassmorphism)
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(24.dp))
                    .background(Color(0xFF1A1C1E).copy(alpha = 0.6f))
                    .border(1.dp, Color.White.copy(alpha = 0.08f), RoundedCornerShape(24.dp))
                    .padding(24.dp)
            ) {
                Column(
                    modifier = Modifier.fillMaxWidth()
                ) {
                    Text(
                        text = "Welcome back",
                        style = MaterialTheme.typography.headlineSmall.copy(
                            fontWeight = FontWeight.SemiBold,
                            color = Color.White
                        )
                    )
                    Spacer(modifier = Modifier.height(4.dp))
                    Text(
                        text = "Access your discovery portal",
                        style = MaterialTheme.typography.bodyMedium.copy(
                            color = Color.White.copy(alpha = 0.7f)
                        )
                    )

                    Spacer(modifier = Modifier.height(24.dp))

                    Text(
                        text = "Email",
                        style = MaterialTheme.typography.labelMedium.copy(color = Color.White.copy(alpha = 0.7f)),
                        modifier = Modifier.padding(start = 4.dp, bottom = 8.dp)
                    )
                    OutlinedTextField(
                        value = email,
                        onValueChange = { email = it },
                        placeholder = { Text("name@example.com", color = Color.White.copy(alpha = 0.4f)) },
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = Color(0xFF1A1C1E),
                            unfocusedContainerColor = Color(0xFF1A1C1E),
                            focusedBorderColor = Color(0xFF95D3BA),
                            unfocusedBorderColor = Color.White.copy(alpha = 0.2f),
                            focusedTextColor = Color.White,
                            unfocusedTextColor = Color.White
                        ),
                        singleLine = true,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email, imeAction = ImeAction.Next),
                        modifier = Modifier.fillMaxWidth().height(56.dp),
                        shape = RoundedCornerShape(12.dp)
                    )

                    Spacer(modifier = Modifier.height(16.dp))

                    Row(
                        modifier = Modifier.fillMaxWidth().padding(horizontal = 4.dp, vertical = 2.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text(
                            text = "Password",
                            style = MaterialTheme.typography.labelMedium.copy(color = Color.White.copy(alpha = 0.7f))
                        )
                        Text(
                            text = "Forgot Password?",
                            style = MaterialTheme.typography.labelSmall.copy(color = Color(0xFFE9C349)),
                            modifier = Modifier.clickable { }
                        )
                    }
                    Spacer(modifier = Modifier.height(6.dp))
                    OutlinedTextField(
                        value = password,
                        onValueChange = { password = it },
                        placeholder = { Text("••••••••", color = Color.White.copy(alpha = 0.4f)) },
                        colors = OutlinedTextFieldDefaults.colors(
                            focusedContainerColor = Color(0xFF1A1C1E),
                            unfocusedContainerColor = Color(0xFF1A1C1E),
                            focusedBorderColor = Color(0xFF95D3BA),
                            unfocusedBorderColor = Color.White.copy(alpha = 0.2f),
                            focusedTextColor = Color.White,
                            unfocusedTextColor = Color.White
                        ),
                        singleLine = true,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password, imeAction = ImeAction.Done),
                        visualTransformation = if (passwordVisible) androidx.compose.ui.text.input.VisualTransformation.None else androidx.compose.ui.text.input.PasswordVisualTransformation(),
                        trailingIcon = {
                            val image = if (passwordVisible) Icons.Default.Visibility else Icons.Default.VisibilityOff
                            IconButton(onClick = { passwordVisible = !passwordVisible }) {
                                Icon(imageVector = image, contentDescription = null, tint = Color.White.copy(alpha = 0.6f))
                            }
                        },
                        modifier = Modifier.fillMaxWidth().height(56.dp),
                        shape = RoundedCornerShape(12.dp)
                    )

                    Spacer(modifier = Modifier.height(24.dp))

                    Button(
                        onClick = onSignInSuccess,
                        colors = ButtonDefaults.buttonColors(
                            containerColor = Color(0xFF95D3BA),
                            contentColor = Color(0xFF003829)
                        ),
                        shape = RoundedCornerShape(28.dp),
                        modifier = Modifier.fillMaxWidth().height(56.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Text("Sign In", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                            Spacer(modifier = Modifier.width(8.dp))
                            Icon(Icons.AutoMirrored.Filled.ArrowForward, contentDescription = null, modifier = Modifier.size(20.dp))
                        }
                    }

                    Spacer(modifier = Modifier.height(24.dp))

                    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                        Box(modifier = Modifier.weight(1f).height(1.dp).background(Color.White.copy(alpha = 0.2f)))
                        Text("OR", style = MaterialTheme.typography.labelSmall, color = Color.White.copy(alpha = 0.4f), modifier = Modifier.padding(horizontal = 16.dp))
                        Box(modifier = Modifier.weight(1f).height(1.dp).background(Color.White.copy(alpha = 0.2f)))
                    }

                    Spacer(modifier = Modifier.height(24.dp))

                    OutlinedButton(
                        onClick = { },
                        border = BorderStroke(1.dp, Color.White.copy(alpha = 0.3f)),
                        colors = ButtonDefaults.outlinedButtonColors(contentColor = Color.White),
                        shape = RoundedCornerShape(28.dp),
                        modifier = Modifier.fillMaxWidth().height(56.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(painter = painterResource(id = R.drawable.ic_google_logo), contentDescription = "Google Logo", modifier = Modifier.size(24.dp), tint = Color.Unspecified)
                            Spacer(modifier = Modifier.width(12.dp))
                            Text("Continue with Google", fontSize = 15.sp, fontWeight = FontWeight.Medium)
                        }
                    }
                }
            }

            Spacer(modifier = Modifier.weight(1f))

            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    text = "New to the community? ",
                    style = MaterialTheme.typography.bodyMedium.copy(color = Color.White.copy(alpha = 0.7f))
                )
                Text(
                    text = "Sign Up",
                    style = MaterialTheme.typography.labelLarge.copy(color = Color(0xFFE9C349), fontWeight = FontWeight.Bold),
                    modifier = Modifier.clickable { }
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AppDrawerWrapper(
    drawerState: DrawerState,
    scope: CoroutineScope,
    viewModel: OnboardingViewModel,
    content: @Composable () -> Unit
) {
    val isDark = viewModel.isDarkMode
    val drawerBgColor = if (isDark) Color(0xFF1E2022).copy(alpha = 0.95f) else Color.White.copy(alpha = 0.95f)
    val textColor = if (isDark) Color(0xFFE2E2E5) else Color(0xFF121416)
    val subTextColor = if (isDark) Color(0xFFBFC9C3) else Color(0xFF121416).copy(alpha = 0.7f)
    val primaryColor = Color(0xFF95D3BA)
    var isLanguageDropdownExpanded by remember { mutableStateOf(false) }
    var showAboutDialog by remember { mutableStateOf(false) }

    if (showAboutDialog) {
        AlertDialog(
            onDismissRequest = { showAboutDialog = false },
            title = { Text("About Ethio-spots") },
            text = { Text("Ethio-spots version 2.4.0\nDiscover the heritage and hidden spots of Ethiopia.") },
            confirmButton = {
                TextButton(onClick = { showAboutDialog = false }) {
                    Text("OK", color = primaryColor)
                }
            },
            containerColor = drawerBgColor,
            titleContentColor = textColor,
            textContentColor = textColor
        )
    }

    ModalNavigationDrawer(
        drawerState = drawerState,
        drawerContent = {
            ModalDrawerSheet(
                drawerContainerColor = drawerBgColor,
                drawerContentColor = textColor,
                modifier = Modifier.width(320.dp)
            ) {
                Column(
                    modifier = Modifier
                        .fillMaxHeight()
                        .padding(24.dp)
                ) {
                    // Header
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(bottom = 24.dp),
                        horizontalArrangement = Arrangement.SpaceBetween,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Text("Settings", color = primaryColor, style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold))
                        IconButton(onClick = { scope.launch { drawerState.close() } }) {
                            Icon(Icons.Default.Close, contentDescription = "Close", tint = subTextColor)
                        }
                    }
                    
                    HorizontalDivider(color = Color.White.copy(alpha = 0.05f), modifier = Modifier.padding(bottom = 24.dp))
                    
                    // Navigation Items
                    Column(verticalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.weight(1f)) {
                        // Dashboard
                        NavigationDrawerItem(
                            label = { Text("Dashboard", style = MaterialTheme.typography.labelLarge) },
                            selected = false,
                            onClick = { 
                                scope.launch { 
                                    drawerState.close() 
                                    viewModel.navigateTo(OnboardingStep.Dashboard)
                                } 
                            },
                            icon = { Icon(Icons.Default.Dashboard, contentDescription = null) },
                            shape = RoundedCornerShape(8.dp),
                            colors = NavigationDrawerItemDefaults.colors(
                                unselectedContainerColor = Color.Transparent, 
                                unselectedTextColor = subTextColor, 
                                unselectedIconColor = subTextColor
                            )
                        )
                        
                        // Language
                        Box {
                            NavigationDrawerItem(
                                label = { Text("Language", style = MaterialTheme.typography.labelLarge) },
                                selected = false,
                                onClick = { isLanguageDropdownExpanded = true },
                                icon = { Icon(Icons.Default.Translate, contentDescription = null) },
                                shape = RoundedCornerShape(8.dp),
                                colors = NavigationDrawerItemDefaults.colors(
                                    unselectedContainerColor = Color.Transparent, 
                                    unselectedTextColor = subTextColor, 
                                    unselectedIconColor = subTextColor
                                )
                            )
                            DropdownMenu(
                                expanded = isLanguageDropdownExpanded,
                                onDismissRequest = { isLanguageDropdownExpanded = false },
                                modifier = Modifier.background(drawerBgColor)
                            ) {
                                AppLanguage.entries.forEach { lang ->
                                    DropdownMenuItem(
                                        text = { Text(lang.nativeName, color = textColor) },
                                        onClick = {
                                            viewModel.toggleLanguage(lang)
                                            isLanguageDropdownExpanded = false
                                            scope.launch { drawerState.close() }
                                        }
                                    )
                                }
                            }
                        }
                        
                        // Theme
                        NavigationDrawerItem(
                            label = { Text("Theme", style = MaterialTheme.typography.labelLarge) },
                            selected = true,
                            onClick = { viewModel.isDarkMode = !viewModel.isDarkMode },
                            icon = { Icon(Icons.Default.DarkMode, contentDescription = null) },
                            badge = {
                                Box(
                                    modifier = Modifier
                                        .size(8.dp)
                                        .background(primaryColor, CircleShape)
                                        .border(1.dp, primaryColor.copy(alpha = 0.6f), CircleShape)
                                )
                            },
                            shape = RoundedCornerShape(8.dp),
                            colors = NavigationDrawerItemDefaults.colors(
                                selectedContainerColor = Color(0xFF064E3B), 
                                selectedTextColor = Color(0xFF80BEA6), 
                                selectedIconColor = Color(0xFF80BEA6)
                            )
                        )
                        
                        // About
                        NavigationDrawerItem(
                            label = { Text("About App", style = MaterialTheme.typography.labelLarge) },
                            selected = false,
                            onClick = { 
                                showAboutDialog = true
                                scope.launch { drawerState.close() } 
                            },
                            icon = { Icon(Icons.Default.Info, contentDescription = null) },
                            shape = RoundedCornerShape(8.dp),
                            colors = NavigationDrawerItemDefaults.colors(
                                unselectedContainerColor = Color.Transparent, 
                                unselectedTextColor = subTextColor, 
                                unselectedIconColor = subTextColor
                            )
                        )
                        
                        // Sign Out
                        NavigationDrawerItem(
                            label = { Text("Sign Out", style = MaterialTheme.typography.labelLarge) },
                            selected = false,
                            onClick = { 
                                scope.launch { 
                                    drawerState.close() 
                                    viewModel.navigateTo(OnboardingStep.Welcome)
                                } 
                            },
                            icon = { Icon(Icons.Default.Logout, contentDescription = null) },
                            shape = RoundedCornerShape(8.dp),
                            colors = NavigationDrawerItemDefaults.colors(
                                unselectedContainerColor = Color.Transparent, 
                                unselectedTextColor = Color(0xFFFFB4AB).copy(alpha = 0.8f), 
                                unselectedIconColor = Color(0xFFFFB4AB).copy(alpha = 0.8f)
                            )
                        )
                    }
                    
                    // Footer Section
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(top = 24.dp)
                            .background(if (isDark) Color(0xFF1A1C1E) else Color(0xFFF0F0F0), RoundedCornerShape(12.dp))
                            .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(12.dp))
                            .padding(16.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                            Box(
                                modifier = Modifier
                                    .size(40.dp)
                                    .background(Color(0xFF064E3B), CircleShape),
                                contentAlignment = Alignment.Center
                            ) {
                                Text("ES", color = primaryColor, fontWeight = FontWeight.Bold)
                            }
                            Column {
                                Text("Ethio-spots Pro", color = textColor, style = MaterialTheme.typography.labelLarge)
                                Text("Version 2.4.0", color = subTextColor, style = MaterialTheme.typography.labelMedium)
                            }
                        }
                    }
                }
            }
        },
        content = content
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomePageScreen(
    viewModel: OnboardingViewModel
) {
    val drawerState = rememberDrawerState(initialValue = DrawerValue.Closed)
    val scope = rememberCoroutineScope()
    val isDark = viewModel.isDarkMode

    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val drawerBgColor = if (isDark) Color(0xFF1A1C1E) else Color(0xFFFFFFFF)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val primaryColor = Color(0xFF95D3BA)

    AppDrawerWrapper(
        drawerState = drawerState,
        scope = scope,
        viewModel = viewModel
    ) {
        Scaffold(
        topBar = {
            TopAppBar(
                title = {
                    Text("Ethio-spots", fontWeight = FontWeight.Bold, color = primaryColor)
                },
                actions = {
                    IconButton(onClick = { }) {
                        Icon(Icons.Default.Search, contentDescription = "Search", tint = textColor)
                    }
                    IconButton(onClick = { }) {
                        Icon(Icons.Default.Notifications, contentDescription = "Notifications", tint = textColor)
                    }
                    IconButton(onClick = { scope.launch { drawerState.open() } }) {
                        Icon(Icons.Default.Menu, contentDescription = "Menu", tint = textColor)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = bgColor
                )
            )
        },
        bottomBar = {
            NavigationBar(
                containerColor = drawerBgColor.copy(alpha = 0.9f), 
                contentColor = textColor
            ) {
                NavigationBarItem(
                    selected = true,
                    onClick = { },
                    icon = { Icon(Icons.Default.Home, contentDescription = null) },
                    label = { Text("Home", fontSize = 11.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = bgColor,
                        selectedTextColor = Color(0xFFE9C349),
                        indicatorColor = Color(0xFFE9C349),
                        unselectedIconColor = Color(0xFF89938D),
                        unselectedTextColor = Color(0xFF89938D)
                    )
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.SavedSpots) },
                    icon = { Icon(Icons.Default.FavoriteBorder, contentDescription = null) },
                    label = { Text("Saved", fontSize = 11.sp, fontWeight = FontWeight.SemiBold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = bgColor,
                        selectedTextColor = Color(0xFFE9C349),
                        indicatorColor = Color(0xFFE9C349),
                        unselectedIconColor = Color(0xFF89938D),
                        unselectedTextColor = Color(0xFF89938D)
                    )
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.Dashboard) },
                    icon = { Icon(Icons.Default.Dashboard, contentDescription = null) },
                    label = { Text("Dashboard", fontSize = 11.sp, fontWeight = FontWeight.SemiBold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = bgColor,
                        selectedTextColor = Color(0xFFE9C349),
                        indicatorColor = Color(0xFFE9C349),
                        unselectedIconColor = Color(0xFF89938D),
                        unselectedTextColor = Color(0xFF89938D)
                    )
                )
            }
        },
        containerColor = bgColor
    ) { paddingValues ->
        val secondaryColor = Color(0xFFE9C349)
        val tertiaryColor = Color(0xFFFFB59D)
        
        val spots = listOf(
            SavedSpotData(
                title = "Tomoca Coffee",
                subtitle = "Addis Ababa's oldest coffee roastery, serving legendary blends since 1953.",
                rating = "4.8",
                tag = "Food & Dining",
                tagColor = primaryColor,
                imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuBWrUTX1lHbK6WNC_ftpT-KmtHDTwPgfk6kTaj5ZVHb9CYDJg1TXGXQKFS5bqoQJblG36z9ACjGJOwiEI3fICsmj2MK87VnN5Oz6cEKIPTzfkscgO9Hxz7ZVn8OSYjbxjX_yY8VqKZ64ZrWEW-5ytJY5kUx2Lb6N7yuV5dtU0PVCYsON4ORWTv8dlxzzNxUhsM7GKvHvZoswsDtvlbkbf48oUbm1C8UBWIe21PiXFz-01vyvtu1o8JzfN2UjjNi3w02ibzGjyGE6g",
                actionText = "Piazza, Addis Ababa",
                actionIcon = Icons.Default.LocationOn
            ),
            SavedSpotData(
                title = "National Museum",
                subtitle = "Home to the world-famous Lucy, charting 3.2 million years of history.",
                rating = "4.7",
                tag = "Culture",
                tagColor = secondaryColor,
                imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuA2UPcEDsCvwsTQsehDfnBzbEJ-mvj6nSTemOWiXHayyi-FkAh01E0ZjxcWGkXMYSDnUhaS-t_E32yV-xCAZpIX3v8GQ7Eq15dnpuP4aLB2a3edl9N4Vaytv36fXA9Gy04dfc8Sb0HTic_BjzixzJPGpUbzDgGKxZgE0rVuVAKsrEquY_QQnZXml94SmvEQCPtC_0DayaK6MBsDKquZpJ-wJTI6YpvzB-5rMeH2NX6lKwruPTTHqPulRXTEgWmkBVbearbF7yKiDQ",
                actionText = "Arat Kilo, Addis Ababa",
                actionIcon = Icons.Default.LocationOn
            ),
            SavedSpotData(
                title = "Entoto Park",
                subtitle = "Breath-taking panoramic views and serene trails above the capital.",
                rating = "4.9",
                tag = "Nature",
                tagColor = tertiaryColor,
                imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuAIWGlZm13xiIXUj0s2yQ39_rd9cPcjanQhl2YL8Xm28gEXX1cYVUGz_Nh2C4OOu8TYOzlpLGiXePc_XC7fyz63HDSI8r20lYLCRKnf38A2i2WgMjUboKFcgBEmI57S2xWpJIX9T7ZjoUZgREJ9hzf7lhxCeoYR0TQuPyrGiQDdX1VDyLVB4uLM9_bCYIuXjqIt6Pd_VCjjzOqdq6QW-xAdBMsYOP3MOUf1AQ8Qfc3O_SSZ5TLJ8G4Uj6Lz1sayWZ2L4cfhQvNJAA",
                actionText = "Entoto Hill, Addis Ababa",
                actionIcon = Icons.Default.LocationOn
            ),
            SavedSpotData(
                title = "Unity Park",
                subtitle = "A journey through Ethiopia's past and present within the Grand Palace.",
                rating = "4.6",
                tag = "Culture",
                tagColor = secondaryColor,
                imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuB3JHMyx87N8W871i5ibjoA8SwQowfDNUQdHQcrJAMm9e6d8MNVp3CaZCq1zTYlBR6k2dJ9Q4PnZxDou4lCutyAiwB-jqMevyc9Q57yzdTL2gYkob8jms0SAoFqU5CJ8p2SFe9HRF_y_nwYK2mP8w0wiCuhBOrIzuuXD7WOjJVTGzl88Bd8TMJGxUnDTVVKdR0fXeXj6y2T2xArTiH_8Rnz_2FggmtazQ_UOKY__5lUt-KQwZhBm5a3ny7znC-kXNiVI8-ZsOibIQ",
                actionText = "Arat Kilo, Addis Ababa",
                actionIcon = Icons.Default.LocationOn
            )
        )

        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .background(bgColor),
            contentPadding = PaddingValues(bottom = 24.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(24.dp))
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 24.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(
                        text = "EXPLORE BY CATEGORY",
                        style = MaterialTheme.typography.labelLarge.copy(
                            color = primaryColor,
                            letterSpacing = 1.5.sp,
                            fontWeight = FontWeight.Bold
                        )
                    )
                }
                Spacer(modifier = Modifier.height(16.dp))
            }
            
            items(spots.size) { index ->
                val spot = spots[index]
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(horizontal = 24.dp, vertical = 8.dp)
                        .clip(RoundedCornerShape(16.dp))
                        .background(if (isDark) Color(0xFF282A2C).copy(alpha = 0.5f) else Color.White)
                        .border(1.dp, textColor.copy(alpha = 0.1f), RoundedCornerShape(16.dp))
                        .clickable { viewModel.navigateTo(OnboardingStep.BusinessDetails) }
                ) {
                    Column(modifier = Modifier.fillMaxWidth()) {
                        Box(modifier = Modifier.fillMaxWidth().height(200.dp)) {
                            coil.compose.AsyncImage(
                                model = spot.imageUrl,
                                contentDescription = spot.title,
                                modifier = Modifier.fillMaxSize(),
                                contentScale = androidx.compose.ui.layout.ContentScale.Crop
                            )
                            Box(
                                modifier = Modifier
                                    .padding(12.dp)
                                    .background(spot.tagColor.copy(alpha = 0.9f), RoundedCornerShape(16.dp))
                                    .padding(horizontal = 12.dp, vertical = 4.dp)
                            ) {
                                Text(
                                    text = spot.tag,
                                    style = MaterialTheme.typography.labelSmall.copy(
                                        color = Color(0xFF121416),
                                        fontWeight = FontWeight.Bold
                                    )
                                )
                            }
                        }
                        
                        Column(modifier = Modifier.padding(20.dp)) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.Top
                            ) {
                                Text(
                                    text = spot.title,
                                    style = MaterialTheme.typography.titleLarge.copy(
                                        fontWeight = FontWeight.Bold,
                                        color = textColor
                                    )
                                )
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(
                                        imageVector = Icons.Default.Star,
                                        contentDescription = "Rating",
                                        tint = secondaryColor,
                                        modifier = Modifier.size(16.dp)
                                    )
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text(
                                        text = spot.rating,
                                        style = MaterialTheme.typography.labelLarge.copy(
                                            color = secondaryColor,
                                            fontWeight = FontWeight.Bold
                                        )
                                    )
                                }
                            }
                            
                            Spacer(modifier = Modifier.height(8.dp))
                            
                            Text(
                                text = spot.subtitle,
                                style = MaterialTheme.typography.bodyMedium.copy(
                                    color = if (isDark) Color(0xFFBFC9C3) else Color(0xFF121416).copy(alpha = 0.7f)
                                ),
                                maxLines = 2,
                                overflow = TextOverflow.Ellipsis
                            )
                            
                            Spacer(modifier = Modifier.height(16.dp))
                            
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(
                                        imageVector = spot.actionIcon,
                                        contentDescription = "Location",
                                        tint = if (isDark) Color(0xFFBFC9C3) else Color(0xFF121416).copy(alpha = 0.7f),
                                        modifier = Modifier.size(16.dp)
                                    )
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Text(
                                        text = spot.actionText,
                                        style = MaterialTheme.typography.labelMedium.copy(
                                            color = if (isDark) Color(0xFFBFC9C3) else Color(0xFF121416).copy(alpha = 0.7f)
                                        )
                                    )
                                }
                                
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Text(
                                        text = "Explore",
                                        style = MaterialTheme.typography.labelLarge.copy(
                                            color = primaryColor,
                                            fontWeight = FontWeight.Bold
                                        )
                                    )
                                    Spacer(modifier = Modifier.width(4.dp))
                                    Icon(
                                        imageVector = Icons.Default.ChevronRight,
                                        contentDescription = "Explore",
                                        tint = primaryColor,
                                        modifier = Modifier.size(16.dp)
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
}


@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DashboardScreen(
    viewModel: OnboardingViewModel
) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val subTextColor = if (isDark) Color.White.copy(alpha = 0.7f) else Color(0xFF121416).copy(alpha = 0.7f)
    val cardBg = if (isDark) Color(0xFF1E2022).copy(alpha = 0.7f) else Color(0xFFFFFFFF)
    val cardBorder = if (isDark) Color.White.copy(alpha = 0.05f) else Color.Black.copy(alpha = 0.05f)
    val primaryColor = Color(0xFF95D3BA)
    val secondaryColor = Color(0xFFE9C349)

    Scaffold(
        containerColor = bgColor,
        bottomBar = {
            NavigationBar(
                containerColor = cardBg,
                contentColor = textColor
            ) {
                NavigationBarItem(
                    selected = true,
                    onClick = { },
                    icon = { Icon(Icons.Default.Dashboard, contentDescription = null) },
                    label = { Text("Dashboard", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = Color(0xFF064E3B),
                        selectedTextColor = Color(0xFF064E3B),
                        indicatorColor = Color.Transparent,
                        unselectedIconColor = subTextColor,
                        unselectedTextColor = subTextColor
                    )
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.ShopManagement) },
                    icon = { Icon(Icons.Default.Store, contentDescription = null) },
                    label = { Text("Shops", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = textColor,
                        selectedTextColor = textColor,
                        indicatorColor = Color.Transparent,
                        unselectedIconColor = subTextColor,
                        unselectedTextColor = subTextColor
                    )
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.ReviewManagement) },
                    icon = { Icon(Icons.Default.RateReview, contentDescription = null) },
                    label = { Text("Review", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = textColor,
                        selectedTextColor = textColor,
                        indicatorColor = Color.Transparent,
                        unselectedIconColor = subTextColor,
                        unselectedTextColor = subTextColor
                    )
                )
            }
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(horizontal = 24.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(16.dp))
                IconButton(
                    onClick = { viewModel.navigateTo(OnboardingStep.HomePage) },
                    modifier = Modifier.offset(x = (-12).dp)
                ) {
                    Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back", tint = textColor)
                }
                
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = "Welcome back,",
                    style = MaterialTheme.typography.labelLarge.copy(color = subTextColor)
                )
                Text(
                    text = "Shop Status",
                    style = MaterialTheme.typography.headlineLarge.copy(
                        fontWeight = FontWeight.Bold,
                        color = textColor
                    )
                )
                Spacer(modifier = Modifier.height(24.dp))
            }

            item {
                // Total Shop Views Card
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(cardBg)
                        .border(1.dp, cardBorder, RoundedCornerShape(12.dp))
                        .padding(16.dp)
                ) {
                    Column {
                        Row(
                            modifier = Modifier.fillMaxWidth(),
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.Top
                        ) {
                            Icon(Icons.Default.Analytics, contentDescription = null, tint = secondaryColor)
                            Text(
                                text = "+12% this month",
                                style = MaterialTheme.typography.labelMedium.copy(
                                    color = primaryColor,
                                    fontWeight = FontWeight.Bold
                                )
                            )
                        }
                        Spacer(modifier = Modifier.height(8.dp))
                        Text(
                            text = "Total Shop Views",
                            style = MaterialTheme.typography.labelMedium.copy(color = subTextColor)
                        )
                        Text(
                            text = "24.8k",
                            style = MaterialTheme.typography.headlineMedium.copy(
                                fontWeight = FontWeight.Bold,
                                color = textColor
                            )
                        )
                    }
                    Icon(
                        Icons.Default.TrendingUp,
                        contentDescription = null,
                        modifier = Modifier
                            .align(Alignment.BottomEnd)
                            .size(80.dp)
                            .offset(x = 16.dp, y = 16.dp),
                        tint = textColor.copy(alpha = 0.05f)
                    )
                }
                Spacer(modifier = Modifier.height(16.dp))
            }

            item {
                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                    // Total Likes Card
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(cardBg)
                            .border(1.dp, cardBorder, RoundedCornerShape(12.dp))
                            .padding(16.dp)
                    ) {
                        Column {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Icon(Icons.Default.Favorite, contentDescription = null, tint = secondaryColor, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(8.dp))
                                Text(text = "Total Likes", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                            }
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = "1,240",
                                style = MaterialTheme.typography.titleLarge.copy(
                                    fontWeight = FontWeight.Bold,
                                    color = textColor
                                )
                            )
                        }
                    }
                    
                    // Avg Rating Card
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(cardBg)
                            .border(1.dp, cardBorder, RoundedCornerShape(12.dp))
                            .padding(16.dp)
                    ) {
                        Column {
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Icon(Icons.Default.Star, contentDescription = null, tint = secondaryColor, modifier = Modifier.size(16.dp))
                                Spacer(modifier = Modifier.width(8.dp))
                                Text(text = "Avg Rating", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                            }
                            Spacer(modifier = Modifier.height(4.dp))
                            Text(
                                text = "4.9",
                                style = MaterialTheme.typography.titleLarge.copy(
                                    fontWeight = FontWeight.Bold,
                                    color = textColor
                                )
                            )
                        }
                    }
                }
                Spacer(modifier = Modifier.height(32.dp))
            }

            item {
                // Reviews Section
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            text = "Reviews",
                            style = MaterialTheme.typography.titleLarge.copy(
                                fontWeight = FontWeight.Bold,
                                color = textColor
                            )
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        Box(
                            modifier = Modifier
                                .clip(RoundedCornerShape(percent = 50))
                                .background(primaryColor.copy(alpha = 0.2f))
                                .padding(horizontal = 8.dp, vertical = 2.dp)
                        ) {
                            Text(
                                text = "12", 
                                style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold, color = primaryColor)
                            )
                        }
                    }
                    Text(
                        text = "View All",
                        style = MaterialTheme.typography.labelMedium.copy(color = secondaryColor),
                        modifier = Modifier.clickable { }
                    )
                }
                Spacer(modifier = Modifier.height(16.dp))
            }

            item {
                // Review 1
                ReviewItem(
                    cardBg = cardBg,
                    cardBorder = cardBorder,
                    textColor = textColor,
                    subTextColor = subTextColor,
                    secondaryColor = secondaryColor,
                    initials = "SA",
                    avatarColor = Color(0xFF7F2400),
                    avatarTextColor = Color(0xFFFFB59D),
                    name = "Sara Ahmed",
                    shopInfo = "Tomoca Coffee",
                    rating = "5.0",
                    comment = "\"The best coffee experience in Addis. The ambiance is perfect for business meetings.\""
                )
                Spacer(modifier = Modifier.height(12.dp))
            }
            
            item {
                // Review 2
                ReviewItem(
                    cardBg = cardBg,
                    cardBorder = cardBorder,
                    textColor = textColor,
                    subTextColor = subTextColor,
                    secondaryColor = secondaryColor,
                    initials = "BK",
                    avatarColor = Color(0xFFAF8D11),
                    avatarTextColor = Color(0xFFE9C349),
                    name = "Brook Kebede",
                    shopInfo = "Abyssinia Restaurant",
                    rating = "4.5",
                    comment = "\"Authentic flavors and great service. Highly recommended for family dinners.\""
                )
                Spacer(modifier = Modifier.height(24.dp))
            }
        }
    }
}

@Composable
fun ReviewItem(
    cardBg: Color,
    cardBorder: Color,
    textColor: Color,
    subTextColor: Color,
    secondaryColor: Color,
    initials: String,
    avatarColor: Color,
    avatarTextColor: Color,
    name: String,
    shopInfo: String,
    rating: String,
    comment: String
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(8.dp))
            .background(cardBg)
            .border(1.dp, cardBorder, RoundedCornerShape(8.dp))
            .padding(16.dp)
    ) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.Top
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(32.dp)
                            .clip(CircleShape)
                            .background(avatarColor),
                        contentAlignment = Alignment.Center
                    ) {
                        Text(text = initials, style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold, color = avatarTextColor))
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text(text = name, style = MaterialTheme.typography.labelLarge.copy(color = textColor))
                        Text(text = shopInfo, style = MaterialTheme.typography.labelSmall.copy(color = subTextColor))
                    }
                }
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Default.Star, contentDescription = null, tint = secondaryColor, modifier = Modifier.size(14.dp))
                    Spacer(modifier = Modifier.width(2.dp))
                    Text(text = rating, style = MaterialTheme.typography.labelSmall.copy(fontWeight = FontWeight.Bold, color = textColor))
                }
            }
            Spacer(modifier = Modifier.height(12.dp))
            Text(
                text = comment, 
                style = MaterialTheme.typography.bodyMedium.copy(color = subTextColor)
            )
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ReviewManagementScreen(
    viewModel: OnboardingViewModel
) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val subTextColor = if (isDark) Color.White.copy(alpha = 0.7f) else Color(0xFF121416).copy(alpha = 0.7f)
    val cardBg = if (isDark) Color(0xFF1A1C1E).copy(alpha = 0.6f) else Color(0xFFFFFFFF)
    val cardBorder = if (isDark) Color.White.copy(alpha = 0.05f) else Color.Black.copy(alpha = 0.05f)
    val primaryColor = Color(0xFF95D3BA)
    val secondaryColor = Color(0xFFE9C349)

    Scaffold(
        containerColor = bgColor,
        topBar = {
            TopAppBar(
                title = { Text("Reviews", fontWeight = FontWeight.Bold, color = primaryColor) },
                navigationIcon = { 
                    IconButton(onClick = { viewModel.navigateTo(OnboardingStep.Dashboard) }) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back", tint = primaryColor)
                    }
                },
                actions = {
                    IconButton(onClick = {}) {
                        Icon(Icons.Default.Notifications, contentDescription = "Notifications", tint = primaryColor)
                    }
                    Box(
                        modifier = Modifier
                            .padding(end = 16.dp)
                            .size(32.dp)
                            .clip(CircleShape)
                            .border(1.dp, primaryColor.copy(alpha = 0.2f), CircleShape)
                            .background(Color.Gray)
                    )
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = bgColor)
            )
        },
        bottomBar = {
            NavigationBar(
                containerColor = Color(0xFF1E2022),
                contentColor = textColor
            ) {
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.Dashboard) },
                    icon = { Icon(Icons.Default.Dashboard, contentDescription = null) },
                    label = { Text("Dashboard", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(unselectedIconColor = subTextColor, unselectedTextColor = subTextColor, indicatorColor = Color.Transparent)
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.ShopManagement) },
                    icon = { Icon(Icons.Default.Store, contentDescription = null) },
                    label = { Text("Shops", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(unselectedIconColor = subTextColor, unselectedTextColor = subTextColor, indicatorColor = Color.Transparent)
                )
                NavigationBarItem(
                    selected = true,
                    onClick = { },
                    icon = { Icon(Icons.Default.RateReview, contentDescription = null) },
                    label = { Text("Reviews", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = Color(0xFF064E3B),
                        selectedTextColor = Color(0xFF064E3B),
                        indicatorColor = Color.Transparent
                    )
                )
            }
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(horizontal = 24.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(16.dp))
                // Summary Section
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(cardBg)
                        .border(1.dp, cardBorder, RoundedCornerShape(12.dp))
                        .padding(24.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Column(
                        horizontalAlignment = Alignment.CenterHorizontally,
                        modifier = Modifier.padding(end = 24.dp)
                    ) {
                        Text(text = "4.9", style = MaterialTheme.typography.displayMedium.copy(fontWeight = FontWeight.Bold, color = secondaryColor))
                        Row {
                            repeat(5) { Icon(Icons.Default.Star, contentDescription = null, tint = secondaryColor, modifier = Modifier.size(16.dp)) }
                        }
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(text = "1,240 reviews", style = MaterialTheme.typography.labelSmall.copy(color = subTextColor))
                    }
                    
                    // Vertical divider
                    Box(modifier = Modifier.width(1.dp).height(80.dp).background(Color.White.copy(alpha = 0.1f)).padding(end = 24.dp))
                    
                    Column(modifier = Modifier.weight(1f).padding(start = 24.dp)) {
                        val dist = listOf(5 to 85f, 4 to 10f, 3 to 3f, 2 to 1f, 1 to 1f)
                        dist.forEach { (stars, pct) -> 
                            Row(verticalAlignment = Alignment.CenterVertically) {
                                Text(text = stars.toString(), style = MaterialTheme.typography.labelSmall.copy(color = textColor), modifier = Modifier.width(16.dp))
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .height(8.dp)
                                        .clip(RoundedCornerShape(percent = 50))
                                        .background(Color(0xFF333537))
                                ) {
                                    Box(modifier = Modifier.fillMaxWidth(pct/100f).height(8.dp).background(primaryColor))
                                }
                                Text(text = "${pct.toInt()}%", style = MaterialTheme.typography.labelSmall.copy(color = subTextColor), modifier = Modifier.width(32.dp), textAlign = TextAlign.End)
                            }
                            Spacer(modifier = Modifier.height(4.dp))
                        }
                    }
                }
                Spacer(modifier = Modifier.height(16.dp))
            }

            item {
                // Filter Chips
                Row(
                    modifier = Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    FilterChip(selected = true, onClick = { }, label = { Text("All Reviews", fontWeight = FontWeight.Bold) }, colors = FilterChipDefaults.filterChipColors(selectedContainerColor = primaryColor, selectedLabelColor = Color(0xFF003829)))
                    FilterChip(selected = false, onClick = { }, label = { Text("With Photos") })
                    FilterChip(selected = false, onClick = { }, label = { Text("Critical") })
                    FilterChip(selected = false, onClick = { }, label = { Text("Positive") })
                }
                Spacer(modifier = Modifier.height(16.dp))
            }

            item {
                ExtendedReviewItem(
                    cardBg = cardBg, cardBorder = cardBorder, textColor = textColor, subTextColor = subTextColor,
                    avatarColor = Color(0xFF282A2C), brandInfoStr = "Tomoca Coffee", primaryColor = primaryColor,
                    name = "Sara Ahmed", time = "2 hours ago", rating = "5.0", 
                    comment = "\"The best coffee experience in Addis. The ambiance is perfect for business meetings. The staff was incredibly attentive...\"",
                    actionText = "Reply", actionIcon = Icons.Default.Reply
                )
                Spacer(modifier = Modifier.height(16.dp))
            }
            
            item {
                ExtendedReviewItem(
                    cardBg = cardBg, cardBorder = cardBorder, textColor = textColor, subTextColor = subTextColor,
                    avatarColor = Color(0xFF282A2C), brandInfoStr = "Yod Abyssinia", primaryColor = primaryColor,
                    name = "Dawit Kebede", time = "5 hours ago", rating = "4.0", 
                    comment = "\"Exceptional traditional food. The Tej was perfect. Only minor issue was the wait time for a table...\"",
                    actionText = "Reply", actionIcon = Icons.Default.Reply
                )
                Spacer(modifier = Modifier.height(16.dp))
            }

            item {
                ExtendedReviewItem(
                    cardBg = cardBg, cardBorder = cardBorder, textColor = textColor, subTextColor = subTextColor,
                    avatarColor = Color(0xFF282A2C), brandInfoStr = "The Mosaic Hotel", primaryColor = primaryColor,
                    name = "Bethany T.", time = "Yesterday", rating = "5.0", 
                    comment = "\"Unmatched rooftop views and great service.\"",
                    actionText = null, actionIcon = null,
                    replyContent = "Thank you so much Bethany! We're glad you enjoyed the rooftop view. We hope to see you again soon."
                )
                Spacer(modifier = Modifier.height(32.dp))
            }
        }
    }
}

@Composable
fun ExtendedReviewItem(
    cardBg: Color,
    cardBorder: Color,
    textColor: Color,
    subTextColor: Color,
    avatarColor: Color,
    brandInfoStr: String,
    primaryColor: Color,
    name: String,
    time: String,
    rating: String,
    comment: String,
    actionText: String? = null,
    actionIcon: ImageVector? = null,
    replyContent: String? = null
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(cardBg)
            .border(1.dp, cardBorder, RoundedCornerShape(12.dp))
            .padding(16.dp)
    ) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.Top
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(CircleShape)
                            .background(avatarColor)
                            .border(1.dp, primaryColor.copy(alpha = 0.1f), CircleShape)
                    )
                    Spacer(modifier = Modifier.width(12.dp))
                    Column {
                        Text(text = name, style = MaterialTheme.typography.labelLarge.copy(color = textColor))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            repeat(rating.substringBefore(".").toInt()) {
                                Icon(Icons.Default.Star, contentDescription = null, tint = Color(0xFFE9C349), modifier = Modifier.size(14.dp))
                            }
                            Spacer(modifier = Modifier.width(4.dp))
                            Text(text = rating, style = MaterialTheme.typography.labelSmall.copy(color = subTextColor))
                        }
                    }
                }
                Text(text = time, style = MaterialTheme.typography.labelSmall.copy(color = subTextColor))
            }
            Spacer(modifier = Modifier.height(12.dp))
            Box(
                modifier = Modifier
                    .clip(RoundedCornerShape(percent = 50))
                    .background(primaryColor.copy(alpha = 0.05f))
                    .padding(horizontal = 8.dp, vertical = 2.dp)
            ) {
                Text(text = brandInfoStr, style = MaterialTheme.typography.labelSmall.copy(color = primaryColor))
            }
            Spacer(modifier = Modifier.height(8.dp))
            Text(
                text = comment,
                style = MaterialTheme.typography.bodyMedium.copy(color = textColor, fontStyle = androidx.compose.ui.text.font.FontStyle.Italic)
            )
            
            if (actionText != null && actionIcon != null) {
                Spacer(modifier = Modifier.height(12.dp))
                HorizontalDivider(color = Color.White.copy(alpha = 0.05f))
                Spacer(modifier = Modifier.height(12.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.End
                ) {
                    Button(
                        onClick = { },
                        colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF064E3B), contentColor = Color(0xFF80BEA6)),
                        shape = RoundedCornerShape(8.dp)
                    ) {
                        Icon(actionIcon, contentDescription = null, modifier = Modifier.size(18.dp))
                        Spacer(modifier = Modifier.width(8.dp))
                        Text(actionText, fontWeight = FontWeight.Bold)
                    }
                }
            }
            
            if (replyContent != null) {
                Spacer(modifier = Modifier.height(12.dp))
                Box(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(8.dp))
                        .background(Color(0xFF0C0E10).copy(alpha = 0.5f))
                        .drawBehind {
                            drawLine(color = primaryColor, start = androidx.compose.ui.geometry.Offset(0f, 0f), end = androidx.compose.ui.geometry.Offset(0f, size.height), strokeWidth = 8f)
                        }
                        .padding(12.dp)
                ) {
                    Column {
                        Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                            Text("Your Reply", style = MaterialTheme.typography.labelMedium.copy(color = primaryColor))
                            Text("10m ago", style = MaterialTheme.typography.labelSmall.copy(color = subTextColor, fontSize = 10.sp))
                        }
                        Spacer(modifier = Modifier.height(4.dp))
                        Text(replyContent, style = MaterialTheme.typography.bodySmall.copy(color = subTextColor))
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ShopManagementScreen(viewModel: OnboardingViewModel) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val subTextColor = if (isDark) Color.White.copy(alpha = 0.7f) else Color(0xFF121416).copy(alpha = 0.7f)
    val cardBg = if (isDark) Color(0xFF1A1C1E).copy(alpha = 0.8f) else Color(0xFFFFFFFF)
    val cardBorder = if (isDark) Color.White.copy(alpha = 0.08f) else Color.Black.copy(alpha = 0.08f)
    val primaryColor = Color(0xFF95D3BA)
    val secondaryColor = Color(0xFFE9C349)
    val errorColor = Color(0xFFFFB4AB)

    Scaffold(
        containerColor = bgColor,
        topBar = {
            TopAppBar(
                title = { Text("Your Shops", fontWeight = FontWeight.Bold, color = primaryColor) },
                navigationIcon = { 
                    IconButton(onClick = { viewModel.navigateTo(OnboardingStep.Dashboard) }) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back", tint = primaryColor)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = bgColor)
            )
        },
        floatingActionButton = {
            FloatingActionButton(
                onClick = { viewModel.navigateTo(OnboardingStep.AddShop) },
                containerColor = primaryColor,
                contentColor = Color(0xFF003829),
                shape = CircleShape,
                modifier = Modifier.padding(bottom = 80.dp)
            ) {
                Icon(Icons.Default.Add, contentDescription = "Add Shop")
            }
        },
        bottomBar = {
            NavigationBar(
                containerColor = Color(0xFF1E2022),
                contentColor = textColor
            ) {
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.Dashboard) },
                    icon = { Icon(Icons.Default.Dashboard, contentDescription = null) },
                    label = { Text("Dashboard", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(unselectedIconColor = subTextColor, unselectedTextColor = subTextColor, indicatorColor = Color.Transparent)
                )
                NavigationBarItem(
                    selected = true,
                    onClick = { },
                    icon = { Icon(Icons.Default.Store, contentDescription = null) },
                    label = { Text("Shops", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = secondaryColor,
                        selectedTextColor = secondaryColor,
                        indicatorColor = Color.Transparent
                    )
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.ReviewManagement) },
                    icon = { Icon(Icons.Default.RateReview, contentDescription = null) },
                    label = { Text("Reviews", fontSize = 10.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(unselectedIconColor = subTextColor, unselectedTextColor = subTextColor, indicatorColor = Color.Transparent)
                )
            }
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(horizontal = 24.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(16.dp))
                // Welcome Section
                Text("Manage Your Shops", style = MaterialTheme.typography.headlineMedium.copy(color = textColor, fontWeight = FontWeight.Bold))
                Spacer(modifier = Modifier.height(4.dp))
                Text("Oversee your business listings across Ethiopia.", style = MaterialTheme.typography.bodyMedium.copy(color = subTextColor))
                Spacer(modifier = Modifier.height(24.dp))
            }

            item {
                ShopCardItem(
                    cardBg = cardBg, cardBorder = cardBorder, textColor = textColor, subTextColor = subTextColor,
                    primaryColor = primaryColor, secondaryColor = secondaryColor, errorColor = errorColor,
                    shopName = "Abyssinia Restaurant", status = "Live", statusColor = primaryColor, isLive = true,
                    imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuD4A3nbrjODgcyWboncSQEKDq8-l4YGM4-uPGI6F5sCxzwemSLikW4Qb5gejUzFooXxzaE6APj1o0Ws0F_ItbB46GHMqpyuFqk_OYQYtZjdaA-A3-bhasC3SCukBXEaq-TiFHwluQFdGiYA7bI8c9T4iXe3r7Y7hDCL5ni9FLOwA2er4q6f0UVT7gfgZKIyYYa3IRHT4gYL8-YdKgjKxt_k4cjDR0TaOsTeWf2sHF5SCOaML4Osi_ii4zLOOZcqBCqiQKG8BsiHFA"
                )
                Spacer(modifier = Modifier.height(16.dp))
            }
            
            item {
                ShopCardItem(
                    cardBg = cardBg, cardBorder = cardBorder, textColor = textColor, subTextColor = subTextColor,
                    primaryColor = primaryColor, secondaryColor = secondaryColor, errorColor = errorColor,
                    shopName = "Unity Park Souvenirs", status = "Pending", statusColor = secondaryColor, isLive = false,
                    imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuDB1CahjC4n0Z_Iw_17GdeXlYQ9P9xY0XS1u7NNJ9HWQfqDorO86axN9ny7qKXPxyjJataBxgwn2XHrBsCmdpblSKmgF5KqoPmv5KSZvSep26xLiLcGI12d9yXWS66JhRJKuk-fM4gmIUuEsPX8jr-vYz8-9oUIt6EsynJvbsNzwjV0cCYTOxeqLo6bwKmz-ByOieOqltpLn6x7z5IIb1nInunaoJTqBODRY12Qb7edqe2wbAE6fuZraiIu7o6fPvb4XQTDOW4uYA"
                )
                Spacer(modifier = Modifier.height(16.dp))
            }

            item {
                ShopCardItem(
                    cardBg = cardBg, cardBorder = cardBorder, textColor = textColor, subTextColor = subTextColor,
                    primaryColor = primaryColor, secondaryColor = secondaryColor, errorColor = errorColor,
                    shopName = "Lalibela Cafe", status = "Live", statusColor = primaryColor, isLive = true,
                    imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuDhhMcJhXG_245gFahkjiT7HIzLNXyH_uQ6WwTEBTIUUsCdfSovzqQEB5b0lKD1vvp_7o69EGrXw3-s7Hkmvacfr5RK1lMTSmvM-j2p4ty4jNfsLzcRvL_139WzCP6saLRWNoiZcbfGWSS4Ujas6Muj8Z43rbht9SRPlXAL-SBHUBhZl3P1zJhTTG9-ZDOY_Z0wJsjw-yJ0Vu47eOg2wGtx23hOjF3pSu1n-xTWS9alE3DrvmTY_kS9uPomasA5LznknFfYSYNxmQ"
                )
                Spacer(modifier = Modifier.height(32.dp))
            }

            item {
                Column(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("Need to list more branches?", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                    Text(
                        "Request a business expansion.", 
                        style = MaterialTheme.typography.labelMedium.copy(color = primaryColor),
                        modifier = Modifier.clickable { }
                    )
                }
                Spacer(modifier = Modifier.height(64.dp))
            }
        }
    }
}

@Composable
fun ShopCardItem(
    cardBg: Color,
    cardBorder: Color,
    textColor: Color,
    subTextColor: Color,
    primaryColor: Color,
    secondaryColor: Color,
    errorColor: Color,
    shopName: String,
    status: String,
    statusColor: Color,
    isLive: Boolean,
    imageUrl: String
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .background(cardBg)
            .border(1.dp, cardBorder, RoundedCornerShape(20.dp))
            .clickable { }
            .padding(16.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically
        ) {
            coil.compose.AsyncImage(
                model = imageUrl,
                contentDescription = null,
                contentScale = androidx.compose.ui.layout.ContentScale.Crop,
                modifier = Modifier
                    .size(80.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .border(1.dp, Color.White.copy(alpha = 0.1f), RoundedCornerShape(12.dp))
            )
            Spacer(modifier = Modifier.width(16.dp))
            Column(modifier = Modifier.weight(1f)) {
                Text(
                    text = shopName, 
                    style = MaterialTheme.typography.bodyLarge.copy(color = textColor, fontWeight = FontWeight.Medium),
                    maxLines = 1, overflow = TextOverflow.Ellipsis
                )
                Spacer(modifier = Modifier.height(4.dp))
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(8.dp)
                            .clip(CircleShape)
                            .background(statusColor)
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(
                        text = status,
                        style = MaterialTheme.typography.labelMedium.copy(color = statusColor, fontWeight = FontWeight.SemiBold)
                    )
                }
            }
            Spacer(modifier = Modifier.width(16.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                IconButton(
                    onClick = { },
                    modifier = Modifier
                        .size(36.dp)
                        .clip(CircleShape)
                        .background(Color(0xFF333537).copy(alpha = 0.5f))
                ) {
                    Icon(Icons.Default.Edit, contentDescription = "Edit", tint = secondaryColor, modifier = Modifier.size(18.dp))
                }
                IconButton(
                    onClick = { },
                    modifier = Modifier
                        .size(36.dp)
                        .clip(CircleShape)
                        .background(Color(0xFF333537).copy(alpha = 0.5f))
                ) {
                    Icon(Icons.Default.Delete, contentDescription = "Delete", tint = errorColor, modifier = Modifier.size(18.dp))
                }
            }
        }
    }
}


@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddShopScreen(viewModel: OnboardingViewModel) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val subTextColor = if (isDark) Color.White.copy(alpha = 0.7f) else Color(0xFF121416).copy(alpha = 0.7f)
    val primaryColor = Color(0xFF95D3BA)
    val cardBg = if (isDark) Color(0xFF1A1C1E) else Color.White
    val borderColor = if (isDark) Color.White.copy(alpha = 0.1f) else Color.Black.copy(alpha = 0.1f)

    var shopName by remember { mutableStateOf("") }
    var phone by remember { mutableStateOf("") }
    var telegram by remember { mutableStateOf("") }
    var whatsapp by remember { mutableStateOf("") }
    var category by remember { mutableStateOf("") }
    var description by remember { mutableStateOf("") }

    Scaffold(
        containerColor = bgColor,
        topBar = {
            TopAppBar(
                title = { Text("Add New Shop", fontWeight = FontWeight.Bold, color = primaryColor) },
                navigationIcon = { 
                    IconButton(onClick = { viewModel.navigateTo(OnboardingStep.ShopManagement) }) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back", tint = primaryColor)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = bgColor.copy(alpha = 0.8f))
            )
        }
    ) { paddingValues ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp, vertical = 24.dp)
        ) {
            // Photo Upload Area
            Text("Media", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(224.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(cardBg)
                    .border(2.dp, borderColor, RoundedCornerShape(12.dp))
                    .clickable { },
                contentAlignment = Alignment.Center
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Box(
                        modifier = Modifier
                            .size(56.dp)
                            .clip(CircleShape)
                            .background(Color(0xFF064E3B).copy(alpha = 0.2f)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(Icons.Default.AddPhotoAlternate, contentDescription = null, tint = primaryColor, modifier = Modifier.size(32.dp))
                    }
                    Spacer(modifier = Modifier.height(16.dp))
                    Text("Add Photo", style = MaterialTheme.typography.labelLarge.copy(color = textColor))
                    Text("High resolution images preferred", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                }
            }
            Spacer(modifier = Modifier.height(24.dp))

            // Shop Name
            Text("Shop Name", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            OutlinedTextField(
                value = shopName,
                onValueChange = { shopName = it },
                placeholder = { Text("e.g. Merkato Traditional Restaurant", color = subTextColor) },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    unfocusedContainerColor = cardBg,
                    focusedContainerColor = cardBg,
                    unfocusedBorderColor = borderColor,
                    focusedBorderColor = primaryColor,
                    focusedTextColor = textColor,
                    unfocusedTextColor = textColor
                ),
                singleLine = true
            )
            Spacer(modifier = Modifier.height(16.dp))

            // Phone Number
            Text("Phone Number", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            Row(modifier = Modifier.fillMaxWidth()) {
                Box(
                    modifier = Modifier
                        .width(80.dp)
                        .height(56.dp)
                        .clip(RoundedCornerShape(12.dp))
                        .background(cardBg)
                        .border(1.dp, borderColor, RoundedCornerShape(12.dp)),
                    contentAlignment = Alignment.Center
                ) {
                    Text("+251", color = subTextColor, style = MaterialTheme.typography.bodyLarge)
                }
                Spacer(modifier = Modifier.width(8.dp))
                OutlinedTextField(
                    value = phone,
                    onValueChange = { phone = it },
                    placeholder = { Text("911 234 567", color = subTextColor) },
                    modifier = Modifier.weight(1f),
                    shape = RoundedCornerShape(12.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        unfocusedContainerColor = cardBg,
                        focusedContainerColor = cardBg,
                        unfocusedBorderColor = borderColor,
                        focusedBorderColor = primaryColor,
                        focusedTextColor = textColor,
                        unfocusedTextColor = textColor
                    ),
                    singleLine = true
                )
            }
            Spacer(modifier = Modifier.height(16.dp))

            // Telegram Link
            Text("Telegram Link", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            OutlinedTextField(
                value = telegram,
                onValueChange = { telegram = it },
                placeholder = { Text("t.me/yourshop", color = subTextColor) },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    unfocusedContainerColor = cardBg,
                    focusedContainerColor = cardBg,
                    unfocusedBorderColor = borderColor,
                    focusedBorderColor = primaryColor,
                    focusedTextColor = textColor,
                    unfocusedTextColor = textColor
                ),
                singleLine = true
            )
            Spacer(modifier = Modifier.height(16.dp))

            // WhatsApp Link
            Text("WhatsApp Link", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            OutlinedTextField(
                value = whatsapp,
                onValueChange = { whatsapp = it },
                placeholder = { Text("wa.me/2519...", color = subTextColor) },
                modifier = Modifier.fillMaxWidth(),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    unfocusedContainerColor = cardBg,
                    focusedContainerColor = cardBg,
                    unfocusedBorderColor = borderColor,
                    focusedBorderColor = primaryColor,
                    focusedTextColor = textColor,
                    unfocusedTextColor = textColor
                ),
                singleLine = true
            )
            Spacer(modifier = Modifier.height(16.dp))

            // Category
            Text("Category", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(56.dp)
                    .clip(RoundedCornerShape(12.dp))
                    .background(cardBg)
                    .border(1.dp, borderColor, RoundedCornerShape(12.dp))
                    .clickable { },
                contentAlignment = Alignment.CenterStart
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    Text(if (category.isEmpty()) "Select a category" else category, color = if (category.isEmpty()) subTextColor else textColor)
                    Icon(Icons.Default.ExpandMore, contentDescription = null, tint = subTextColor)
                }
            }
            Spacer(modifier = Modifier.height(16.dp))

            // Description
            Text("Description", style = MaterialTheme.typography.labelLarge.copy(color = subTextColor, fontWeight = FontWeight.SemiBold))
            Spacer(modifier = Modifier.height(8.dp))
            OutlinedTextField(
                value = description,
                onValueChange = { description = it },
                placeholder = { Text("Tell visitors what makes this spot special...", color = subTextColor) },
                modifier = Modifier.fillMaxWidth().height(120.dp),
                shape = RoundedCornerShape(12.dp),
                colors = OutlinedTextFieldDefaults.colors(
                    unfocusedContainerColor = cardBg,
                    focusedContainerColor = cardBg,
                    unfocusedBorderColor = borderColor,
                    focusedBorderColor = primaryColor,
                    focusedTextColor = textColor,
                    unfocusedTextColor = textColor
                )
            )
            Spacer(modifier = Modifier.height(24.dp))

            // Additional Details Bento
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(16.dp)) {
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(12.dp))
                        .background(cardBg)
                        .border(1.dp, borderColor, RoundedCornerShape(12.dp))
                        .clickable { }
                        .padding(16.dp)
                ) {
                    Column {
                        Icon(Icons.Default.LocationOn, contentDescription = null, tint = primaryColor)
                        Spacer(modifier = Modifier.height(8.dp))
                        Text("Set Location", style = MaterialTheme.typography.labelLarge.copy(color = textColor))
                        Text("Pin on map", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                    }
                }
                Box(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(12.dp))
                        .background(cardBg)
                        .border(1.dp, borderColor, RoundedCornerShape(12.dp))
                        .clickable { viewModel.navigateTo(OnboardingStep.BusinessHours) }
                        .padding(16.dp)
                ) {
                    Column {
                        Icon(Icons.Default.Schedule, contentDescription = null, tint = primaryColor)
                        Spacer(modifier = Modifier.height(8.dp))
                        Text("Business Hours", style = MaterialTheme.typography.labelLarge.copy(color = textColor))
                        Text("Open/Close times", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                    }
                }
            }
            Spacer(modifier = Modifier.height(32.dp))

            // Upload Button
            Button(
                onClick = { viewModel.navigateTo(OnboardingStep.ShopManagement) },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(56.dp),
                shape = RoundedCornerShape(12.dp),
                colors = ButtonDefaults.buttonColors(
                    containerColor = Color(0xFF064E3B),
                    contentColor = Color(0xFF80BEA6)
                )
            ) {
                Icon(Icons.Default.CloudUpload, contentDescription = null)
                Spacer(modifier = Modifier.width(8.dp))
                Text("Upload Shop", style = MaterialTheme.typography.headlineSmall.copy(fontSize = 18.sp, fontWeight = FontWeight.SemiBold))
            }
            Spacer(modifier = Modifier.height(48.dp))
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BusinessHoursScreen(viewModel: OnboardingViewModel) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val subTextColor = if (isDark) Color.White.copy(alpha = 0.7f) else Color(0xFF121416).copy(alpha = 0.7f)
    val primaryColor = Color(0xFF95D3BA)
    val cardBg = if (isDark) Color(0xFF1A1C1E).copy(alpha = 0.6f) else Color.White
    val borderColor = if (isDark) Color.White.copy(alpha = 0.05f) else Color.Black.copy(alpha = 0.05f)

    Scaffold(
        containerColor = bgColor,
        topBar = {
            TopAppBar(
                title = { 
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text("Business Hours", fontWeight = FontWeight.Bold, color = primaryColor) 
                    }
                },
                navigationIcon = { 
                    IconButton(onClick = { viewModel.navigateTo(OnboardingStep.AddShop) }) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back", tint = primaryColor)
                    }
                },
                actions = {
                    TextButton(onClick = { viewModel.navigateTo(OnboardingStep.AddShop) }) {
                        Text("Save", color = primaryColor, style = MaterialTheme.typography.labelLarge)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = bgColor.copy(alpha = 0.8f))
            )
        },
        bottomBar = {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(Brush.verticalGradient(listOf(Color.Transparent, bgColor, bgColor)))
                    .padding(24.dp),
                contentAlignment = Alignment.Center
            ) {
                Button(
                    onClick = { viewModel.navigateTo(OnboardingStep.AddShop) },
                    modifier = Modifier.fillMaxWidth().height(56.dp),
                    shape = RoundedCornerShape(12.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = Color(0xFF064E3B), contentColor = Color(0xFF80BEA6))
                ) {
                    Icon(Icons.Default.Save, contentDescription = null, modifier = Modifier.size(20.dp))
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("Save Changes", fontWeight = FontWeight.Bold)
                }
            }
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(horizontal = 24.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(16.dp))
                Text("Manage Availability", style = MaterialTheme.typography.headlineMedium.copy(color = textColor, fontWeight = FontWeight.Bold))
                Spacer(modifier = Modifier.height(8.dp))
                Text("Set your weekly operating hours. Customers will see these times on your business profile.", style = MaterialTheme.typography.bodyMedium.copy(color = subTextColor))
                Spacer(modifier = Modifier.height(24.dp))
            }

            val days = listOf(
                "Monday" to true,
                "Tuesday" to true,
                "Wednesday" to true,
                "Thursday" to true,
                "Friday" to false,
                "Saturday" to true,
                "Sunday" to true
            )

            items(days.size) { index ->
                val (day, isOpen) = days[index]
                BusinessHourItem(
                    day = day, 
                    isOpen = isOpen, 
                    cardBg = cardBg, 
                    borderColor = borderColor,
                    textColor = textColor,
                    subTextColor = subTextColor,
                    primaryColor = primaryColor
                )
                Spacer(modifier = Modifier.height(16.dp))
            }
            
            item {
                Spacer(modifier = Modifier.height(80.dp))
            }
        }
    }
}

@Composable
fun BusinessHourItem(
    day: String,
    isOpen: Boolean,
    cardBg: Color,
    borderColor: Color,
    textColor: Color,
    subTextColor: Color,
    primaryColor: Color
) {
    var checked by remember { mutableStateOf(isOpen) }

    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(12.dp))
            .background(cardBg)
            .border(1.dp, borderColor, RoundedCornerShape(12.dp))
            .alpha(if (checked) 1f else 0.6f)
            .padding(16.dp)
    ) {
        Column {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(48.dp)
                            .clip(RoundedCornerShape(8.dp))
                            .background(if (checked) Color(0xFF064E3B).copy(alpha = 0.2f) else Color(0xFF333537)),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(if (checked) Icons.Default.CalendarToday else Icons.Default.EventBusy, contentDescription = null, tint = if (checked) primaryColor else subTextColor)
                    }
                    Spacer(modifier = Modifier.width(16.dp))
                    Column {
                        Text(day, style = MaterialTheme.typography.labelLarge.copy(color = textColor))
                        Text(if (checked) "Operational" else "Rest Day", style = MaterialTheme.typography.labelSmall.copy(color = subTextColor, fontSize = 10.sp))
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Switch(
                        checked = checked,
                        onCheckedChange = { checked = it },
                        colors = SwitchDefaults.colors(
                            checkedThumbColor = Color.White,
                            checkedTrackColor = Color(0xFF064E3B),
                            uncheckedThumbColor = Color.White,
                            uncheckedTrackColor = Color(0xFF333537)
                        )
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    Text(if (checked) "Open" else "Closed", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                }

                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier
                        .clip(RoundedCornerShape(8.dp))
                        .background(Color(0xFF1A1C1E))
                        .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(8.dp))
                        .padding(4.dp)
                ) {
                    val defaultStart = if (day == "Saturday" || day == "Sunday") "10:00" else "09:00"
                    val defaultEnd = if (day == "Saturday") "22:00" else if (day == "Sunday") "21:00" else "20:00"
                    
                    Text(if (checked) defaultStart else "00:00", style = MaterialTheme.typography.labelMedium.copy(color = if (checked) textColor else subTextColor), modifier = Modifier.padding(4.dp))
                    Text("to", style = MaterialTheme.typography.labelSmall.copy(color = subTextColor, fontSize = 10.sp), modifier = Modifier.padding(horizontal = 4.dp))
                    Text(if (checked) defaultEnd else "00:00", style = MaterialTheme.typography.labelMedium.copy(color = if (checked) textColor else subTextColor), modifier = Modifier.padding(4.dp))
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SavedSpotsScreen(viewModel: OnboardingViewModel) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color(0xFFE2E2E5) else Color(0xFF121416)
    val subTextColor = if (isDark) Color(0xFFBFC9C3) else Color(0xFF121416).copy(alpha = 0.7f)
    val primaryColor = Color(0xFF95D3BA)
    val secondaryColor = Color(0xFFE9C349)
    val tertiaryColor = Color(0xFFFFB59D)
    val cardBg = if (isDark) Color(0xFF1A1C1E).copy(alpha = 0.8f) else Color.White
    val borderColor = if (isDark) Color.White.copy(alpha = 0.05f) else Color.Black.copy(alpha = 0.05f)
    val errorColor = Color(0xFFFFB4AB)

    val drawerState = rememberDrawerState(initialValue = DrawerValue.Closed)
    val scope = rememberCoroutineScope()
    var spots by remember { mutableStateOf(listOf(
        SavedSpotData(
            title = "Tomoca Coffee",
            subtitle = "The pioneer of Ethiopian coffee roasting since 1953. Experience the true soul of Addis in every sip of their signature bold macchiato.",
            rating = "4.9",
            tag = "Food & Dining",
            tagColor = primaryColor,
            imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuCOw0FaHKkMERBvmpw_jZ_DS1KTtqKvSw0Lt2wE9EF-Edb1qRqWVzgvoJXaf04N2mHixSWHgn8-cwpY1vzqXxNZNNTNMCyHPoKG3TUMWHo7WyDXas3VRtzLA1qAEhDqROJ5ekhZe0U-J9UNTogPnpEt_a5lsxZKyOfu_0qRCBEdg_2n7e1ja18Q6IjUzfyI8v2duRnB5ShZtLDuBoRotOnjeD_HUfwY5u1EVw_TNz3ULrtAwXiQtFWXg8lrwjyzFJwJWXqRHMC8Tw",
            actionText = "Get Directions",
            actionIcon = Icons.Default.NearMe
        ),
        SavedSpotData(
            title = "Entoto Park",
            subtitle = "A majestic mountain escape offering breathtaking city views, hiking trails, and a sanctuary of ancient eucalyptus trees.",
            rating = "4.8",
            tag = "Nature",
            tagColor = secondaryColor,
            imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuALO6csfVCybcsFGGnvC_4zQgi6ALkJtZepJFjRJ9vd9XWI2s3Qd8R9J8suF2OtcdTiF6eGGXL1yiVF7R_o4oKYdGgAWgBt3soXYRaRwU_kkb4Zn2yMOARjrj7dbpj3Xv3x9Us86gYPH_L6tTU6PaYE9Cwwl7s_y7K7IAWiQR03o4Mb_YAXAXHMV_lb8g3MxzH4IyxLiYopfREG1QCFY59G3qsubBwEPioXRgVGqWYVC_DNzjgoJzovaFifeH7wf99uqR3438AbGg",
            actionText = "Book a Guide",
            actionIcon = Icons.Default.Hiking
        ),
        SavedSpotData(
            title = "Unity Park",
            subtitle = "Located within the National Palace, this park blends history, nature, and modern Ethiopian heritage in a world-class venue.",
            rating = "4.7",
            tag = "Culture",
            tagColor = tertiaryColor,
            imageUrl = "https://lh3.googleusercontent.com/aida-public/AB6AXuDBKe-aUcnIvwe5m8p4kZFX5xsn5imyhWNatNWew2nMPyXUHf-KVoJkHsFGb3EWSUPB2VdL3v5jXU-xvINcCALDo-No9R2OoM8-Z2ZdhpKgeH624s6pkP_f6xgK-diSZZ8dPefJF71MXszeCDpnE6xC7U33X8NR9htAyhEcKBfCKGYEH0zbgaAFWXFf0T2XN3I5kJMr0etsvNpzOYWNvpTdxTkcHpG7m2uvAtb0ByGH5q6hmMtOciZjW3YRU0X3DZyGRy-6ZOfcnQ",
            actionText = "View Exhibition",
            actionIcon = Icons.Default.Museum
        )
    )) }

    AppDrawerWrapper(drawerState, scope, viewModel) {
        Scaffold(
            containerColor = bgColor,
            modifier = Modifier.fillMaxSize().drawBehind {
                drawRect(
                    Brush.radialGradient(
                        colors = listOf(primaryColor.copy(alpha = 0.08f), Color.Transparent),
                        center = Offset(size.width, 0f),
                        radius = size.width * 0.8f
                    )
                )
            },
            topBar = {
                TopAppBar(
                    title = { 
                        Box(modifier = Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                            Text("SAVED SPOTS", color = primaryColor, style = MaterialTheme.typography.headlineMedium.copy(fontWeight = FontWeight.Bold))
                        }
                    },
                    navigationIcon = {
                        IconButton(onClick = { scope.launch { drawerState.open() } }) {
                            Icon(Icons.Default.Menu, contentDescription = "Menu", tint = primaryColor)
                        }
                    },
                actions = {
                    IconButton(onClick = { }) {
                        Icon(Icons.Default.Search, contentDescription = "Search", tint = primaryColor)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.Transparent)
            )
        },
        bottomBar = {
            NavigationBar(
                containerColor = Color(0xFF1E2022).copy(alpha = 0.9f),
                tonalElevation = 8.dp
            ) {
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.HomePage) },
                    icon = { Icon(Icons.Default.Explore, contentDescription = null) },
                    label = { Text("Discovery", fontSize = 11.sp, fontWeight = FontWeight.SemiBold) },
                    colors = NavigationBarItemDefaults.colors(
                        unselectedIconColor = Color(0xFF89938D),
                        unselectedTextColor = Color(0xFF89938D)
                    )
                )
                NavigationBarItem(
                    selected = true,
                    onClick = { },
                    icon = { Icon(Icons.Default.Bookmark, contentDescription = null) },
                    label = { Text("Saved", fontSize = 11.sp, fontWeight = FontWeight.Bold) },
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = secondaryColor,
                        selectedTextColor = secondaryColor,
                        indicatorColor = Color.Transparent
                    )
                )
                NavigationBarItem(
                    selected = false,
                    onClick = { viewModel.navigateTo(OnboardingStep.Dashboard) },
                    icon = { Icon(Icons.Default.Person, contentDescription = null) },
                    label = { Text("Profile", fontSize = 11.sp, fontWeight = FontWeight.SemiBold) },
                    colors = NavigationBarItemDefaults.colors(
                        unselectedIconColor = Color(0xFF89938D),
                        unselectedTextColor = Color(0xFF89938D)
                    )
                )
            }
        }
    ) { paddingValues ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(paddingValues)
                .padding(horizontal = 24.dp)
        ) {
            item {
                Spacer(modifier = Modifier.height(16.dp))
                Text("YOUR COLLECTION", style = MaterialTheme.typography.labelLarge.copy(color = secondaryColor, letterSpacing = 2.sp))
                Spacer(modifier = Modifier.height(4.dp))
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.Bottom
                ) {
                    Text("Archived Gems", style = MaterialTheme.typography.headlineLarge.copy(fontWeight = FontWeight.Bold, color = textColor))
                    Text("${spots.size} Spots Saved", style = MaterialTheme.typography.labelMedium.copy(color = subTextColor))
                }
                Spacer(modifier = Modifier.height(24.dp))
            }

            if (spots.isEmpty()) {
                item {
                    Box(
                        modifier = Modifier.fillMaxWidth().height(400.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                            Box(
                                modifier = Modifier
                                    .size(96.dp)
                                    .clip(CircleShape)
                                    .background(Color(0xFF1E2022))
                                    .border(1.dp, Color.White.copy(alpha = 0.05f), CircleShape),
                                contentAlignment = Alignment.Center
                            ) {
                                Icon(Icons.Default.Bookmark, contentDescription = null, tint = subTextColor, modifier = Modifier.size(36.dp))
                            }
                            Spacer(modifier = Modifier.height(16.dp))
                            Text("No spots saved yet", style = MaterialTheme.typography.headlineSmall.copy(color = textColor, fontWeight = FontWeight.Bold))
                            Spacer(modifier = Modifier.height(8.dp))
                            Text("Start exploring Addis to build your personal collection.", style = MaterialTheme.typography.bodyMedium.copy(color = subTextColor, textAlign = TextAlign.Center))
                            Spacer(modifier = Modifier.height(24.dp))
                            Button(
                                onClick = { viewModel.navigateTo(OnboardingStep.HomePage) },
                                colors = ButtonDefaults.buttonColors(containerColor = primaryColor, contentColor = Color(0xFF003829)),
                                modifier = Modifier.height(56.dp).padding(horizontal = 32.dp),
                                shape = RoundedCornerShape(12.dp)
                            ) {
                                Text("Explore Spots", fontWeight = FontWeight.Bold)
                            }
                        }
                    }
                }
            } else {
                items(spots.size) { index ->
                    val spot = spots[index]
                    SavedSpotCard(
                        spot = spot,
                        cardBg = cardBg,
                        borderColor = borderColor,
                        textColor = textColor,
                        subTextColor = subTextColor,
                        secondaryColor = secondaryColor,
                        onRemove = { spots = spots.filter { it.title != spot.title } }
                    )
                    Spacer(modifier = Modifier.height(16.dp))
                }
            }
            
            item {
                Spacer(modifier = Modifier.height(80.dp))
            }
        }
    }
    }
}

data class SavedSpotData(
    val title: String,
    val subtitle: String,
    val rating: String,
    val tag: String,
    val tagColor: Color,
    val imageUrl: String,
    val actionText: String,
    val actionIcon: androidx.compose.ui.graphics.vector.ImageVector
)

@Composable
fun SavedSpotCard(
    spot: SavedSpotData,
    cardBg: Color,
    borderColor: Color,
    textColor: Color,
    subTextColor: Color,
    secondaryColor: Color,
    onRemove: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(20.dp))
            .background(cardBg)
            .border(1.dp, borderColor, RoundedCornerShape(20.dp))
            .clickable { }
    ) {
        Column {
            Box(modifier = Modifier.fillMaxWidth().height(250.dp)) {
                coil.compose.AsyncImage(
                    model = spot.imageUrl,
                    contentDescription = null,
                    contentScale = androidx.compose.ui.layout.ContentScale.Crop,
                    modifier = Modifier.fillMaxSize()
                )
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(
                            Brush.verticalGradient(
                                colors = listOf(Color.Transparent, Color.Transparent, Color(0xFF121416).copy(alpha = 0.8f))
                            )
                        )
                )
                
                IconButton(
                    onClick = onRemove,
                    modifier = Modifier
                        .align(Alignment.TopEnd)
                        .padding(16.dp)
                        .size(40.dp)
                        .clip(CircleShape)
                        .background(Color(0xFF1E2022).copy(alpha = 0.8f))
                ) {
                    Icon(Icons.Default.Favorite, contentDescription = "Remove", tint = spot.tagColor)
                }
                
                Box(
                    modifier = Modifier
                        .align(Alignment.BottomStart)
                        .padding(16.dp)
                        .clip(RoundedCornerShape(50))
                        .background(spot.tagColor.copy(alpha = 0.2f))
                        .border(1.dp, spot.tagColor.copy(alpha = 0.3f), RoundedCornerShape(50))
                        .padding(horizontal = 12.dp, vertical = 4.dp)
                ) {
                    Text(
                        text = spot.tag.uppercase(),
                        style = MaterialTheme.typography.labelSmall.copy(
                            color = spot.tagColor,
                            fontWeight = FontWeight.Bold,
                            fontSize = 10.sp,
                            letterSpacing = 1.sp
                        )
                    )
                }
            }
            
            Column(modifier = Modifier.padding(24.dp)) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceBetween,
                    verticalAlignment = Alignment.Top
                ) {
                    Text(
                        text = spot.title,
                        style = MaterialTheme.typography.headlineSmall.copy(color = textColor, fontWeight = FontWeight.Bold)
                    )
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.Star, contentDescription = null, tint = secondaryColor, modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text(spot.rating, style = MaterialTheme.typography.labelLarge.copy(color = secondaryColor, fontWeight = FontWeight.Bold))
                    }
                }
                Spacer(modifier = Modifier.height(8.dp))
                Text(
                    text = spot.subtitle,
                    style = MaterialTheme.typography.bodyLarge.copy(color = subTextColor),
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis
                )
                Spacer(modifier = Modifier.height(16.dp))
                
                if (spot.tag == "Nature") {
                    Button(
                        onClick = { },
                        modifier = Modifier.fillMaxWidth().height(48.dp),
                        shape = RoundedCornerShape(8.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = Color.Transparent, contentColor = secondaryColor),
                        border = BorderStroke(2.dp, secondaryColor)
                    ) {
                        Text(spot.actionText, fontWeight = FontWeight.Bold)
                        Spacer(modifier = Modifier.width(8.dp))
                        Icon(spot.actionIcon, contentDescription = null, modifier = Modifier.size(16.dp))
                    }
                } else {
                    Button(
                        onClick = { },
                        modifier = Modifier.fillMaxWidth().height(48.dp),
                        shape = RoundedCornerShape(8.dp),
                        colors = ButtonDefaults.buttonColors(containerColor = spot.tagColor, contentColor = Color(0xFF003829))
                    ) {
                        Text(spot.actionText, fontWeight = FontWeight.Bold)
                        Spacer(modifier = Modifier.width(8.dp))
                        Icon(spot.actionIcon, contentDescription = null, modifier = Modifier.size(16.dp))
                    }
                }
            }
        }
    }
}

@Composable
fun BusinessDetailsScreen(
    viewModel: OnboardingViewModel
) {
    val isDark = viewModel.isDarkMode
    val bgColor = if (isDark) Color(0xFF121416) else Color(0xFFF0F0F0)
    val textColor = if (isDark) Color.White else Color(0xFF121416)
    val subTextColor = if (isDark) Color(0xFFBFC9C3) else Color(0xFF121416).copy(alpha = 0.7f)
    val primaryColor = Color(0xFF95D3BA)
    val secondaryColor = Color(0xFFE9C349)
    val surfaceColor = if (isDark) Color(0xFF1E2022).copy(alpha = 0.6f) else Color.White.copy(alpha = 0.6f)

    val scrollState = rememberScrollState()
    
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(bgColor)
    ) {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(scrollState)
                .padding(bottom = 32.dp)
        ) {
            // Hero Section
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .height(397.dp)
            ) {
                coil.compose.AsyncImage(
                    model = "https://lh3.googleusercontent.com/aida-public/AB6AXuBqzqnf0xIWTlnR5_O4TBQ2lNJXj7BOx0BPJc9pPNyS2OxLQFEA9m_vaS_BpK-MzG1_M24J7D7mXTgw2sq1ek8ZJbB7CW_sU04NuYYyLjtnx9042YFV6Q4BE2Ppt20Dn9q-qwR3X9lOE77p9vPof8l7Fh2UhjjMVxKxz-RiE4zm14feQygUMz8pBhhtqGbRyslOr6Zwdwj4Qierf8EYO55-FPoH3ONDEGmo_oMvMs3y0C0LW-0mKteI2VWFtmURyhX4jvzRd7ci8A",
                    contentDescription = "Habesha Excellence",
                    modifier = Modifier.fillMaxSize(),
                    contentScale = androidx.compose.ui.layout.ContentScale.Crop
                )
                
                // Gradient overlay
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .background(
                            Brush.verticalGradient(
                                colors = listOf(Color.Transparent, bgColor.copy(alpha = 0.8f), bgColor),
                                startY = 100f
                            )
                        )
                )

                // Back and Share buttons
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .padding(top = 48.dp, start = 24.dp, end = 24.dp),
                    horizontalArrangement = Arrangement.SpaceBetween
                ) {
                    IconButton(
                        onClick = { viewModel.navigateTo(OnboardingStep.HomePage) },
                        modifier = Modifier
                            .size(40.dp)
                            .clip(CircleShape)
                            .background(surfaceColor)
                            .border(1.dp, Color.White.copy(alpha = 0.05f), CircleShape)
                    ) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back", tint = primaryColor)
                    }
                    IconButton(
                        onClick = { },
                        modifier = Modifier
                            .size(40.dp)
                            .clip(CircleShape)
                            .background(surfaceColor)
                            .border(1.dp, Color.White.copy(alpha = 0.05f), CircleShape)
                    ) {
                        Icon(Icons.Default.Share, contentDescription = "Share", tint = primaryColor)
                    }
                }

                // Title Area
                Column(
                    modifier = Modifier
                        .align(Alignment.BottomStart)
                        .padding(24.dp)
                ) {
                    Row(
                        modifier = Modifier.padding(bottom = 8.dp),
                        horizontalArrangement = Arrangement.spacedBy(8.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .border(1.dp, primaryColor.copy(alpha = 0.2f), CircleShape)
                                .background(primaryColor.copy(alpha = 0.1f), CircleShape)
                                .padding(horizontal = 12.dp, vertical = 4.dp)
                        ) {
                            Text("Cultural", color = primaryColor, style = MaterialTheme.typography.labelSmall)
                        }
                        Box(
                            modifier = Modifier
                                .border(1.dp, secondaryColor.copy(alpha = 0.2f), CircleShape)
                                .background(secondaryColor.copy(alpha = 0.1f), CircleShape)
                                .padding(horizontal = 12.dp, vertical = 4.dp)
                        ) {
                            Text("Fine Dining", color = secondaryColor, style = MaterialTheme.typography.labelSmall)
                        }
                    }
                    
                    Text(
                        text = "Habesha Excellence",
                        style = MaterialTheme.typography.headlineLarge.copy(
                            fontWeight = FontWeight.Bold,
                            color = textColor,
                            fontSize = 32.sp
                        ),
                        modifier = Modifier.padding(bottom = 4.dp)
                    )
                    
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Default.Star, contentDescription = "Rating", tint = secondaryColor, modifier = Modifier.size(16.dp))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("4.9", style = MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Bold, color = textColor))
                        Spacer(modifier = Modifier.width(4.dp))
                        Text("(124 Reviews)", style = MaterialTheme.typography.bodyMedium.copy(color = subTextColor))
                    }
                }
            }

            // Tabs
            var selectedTab by remember { mutableStateOf(0) }
            val tabs = listOf("Info", "Reviews", "Location")
            
            TabRow(
                selectedTabIndex = selectedTab,
                containerColor = Color.Transparent,
                contentColor = primaryColor,
                            indicator = { tabPositions ->
                                TabRowDefaults.SecondaryIndicator(
                                    Modifier.tabIndicatorOffset(tabPositions[selectedTab]),
                                    color = primaryColor
                                )
                            },
                modifier = Modifier.padding(horizontal = 24.dp)
            ) {
                tabs.forEachIndexed { index, title ->
                    Tab(
                        selected = selectedTab == index,
                        onClick = { selectedTab = index },
                        text = {
                            Text(
                                text = title,
                                style = MaterialTheme.typography.labelLarge.copy(
                                    color = if (selectedTab == index) primaryColor else subTextColor
                                )
                            )
                        }
                    )
                }
            }

            // Content
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(24.dp),
                verticalArrangement = Arrangement.spacedBy(40.dp)
            ) {
                if (selectedTab == 0) {
                    // About
                    Column {
                        Text(
                            text = "About the Experience",
                            style = MaterialTheme.typography.titleLarge.copy(
                                fontWeight = FontWeight.Bold,
                                color = primaryColor
                            ),
                            modifier = Modifier.padding(bottom = 16.dp)
                        )
                        Text(
                            text = "Step into a world where ancient traditions meet contemporary luxury. Habesha Excellence offers more than just a meal; it's a sensory journey through the heart of Ethiopia. Our space resonates with the soul-stirring sounds of the Kirar and Masinqo, performed live nightly. Every dish is a masterpiece of gourmet heritage, prepared with premium spices sourced directly from the Ethiopian highlands.",
                            style = MaterialTheme.typography.bodyLarge.copy(lineHeight = 28.sp),
                            color = subTextColor
                        )
                    }

                    // Grids
                    Column(
                        verticalArrangement = Arrangement.spacedBy(16.dp)
                    ) {
                        // Business Hours Card
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(12.dp))
                                .background(surfaceColor)
                                .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(12.dp))
                                .padding(24.dp)
                        ) {
                            Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(Icons.Default.Schedule, contentDescription = "Hours", tint = primaryColor)
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text("Business Hours", style = MaterialTheme.typography.titleLarge.copy(color = primaryColor, fontWeight = FontWeight.SemiBold))
                                }
                                
                                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text("Mon - Thu", color = subTextColor)
                                        Text("12:00 PM - 11:00 PM", color = textColor, fontWeight = FontWeight.Bold)
                                    }
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text("Fri - Sat", color = subTextColor)
                                        Text("12:00 PM - 02:00 AM", color = secondaryColor, fontWeight = FontWeight.Bold)
                                    }
                                    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                        Text("Sunday", color = subTextColor)
                                        Text("10:00 AM - 10:00 PM", color = textColor, fontWeight = FontWeight.Bold)
                                    }
                                }
                                
                                Box(
                                    modifier = Modifier
                                        .background(primaryColor.copy(alpha = 0.1f), RoundedCornerShape(8.dp))
                                        .border(1.dp, primaryColor.copy(alpha = 0.2f), RoundedCornerShape(8.dp))
                                        .padding(horizontal = 12.dp, vertical = 8.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Row(verticalAlignment = Alignment.CenterVertically) {
                                        Box(modifier = Modifier.size(8.dp).background(primaryColor, CircleShape))
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text("OPEN NOW", color = primaryColor, style = MaterialTheme.typography.labelMedium.copy(letterSpacing = 1.sp))
                                    }
                                }
                            }
                        }

                        // Connect Card
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(12.dp))
                                .background(surfaceColor)
                                .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(12.dp))
                                .padding(24.dp)
                        ) {
                            Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(Icons.Default.ContactSupport, contentDescription = "Connect", tint = primaryColor)
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text("Connect", style = MaterialTheme.typography.titleLarge.copy(color = primaryColor, fontWeight = FontWeight.SemiBold))
                                }
                                
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .clip(RoundedCornerShape(8.dp))
                                            .background(if (isDark) Color(0xFF1E2022) else Color(0xFFE0E0E0))
                                            .clickable { }
                                            .padding(16.dp),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                            Icon(Icons.Default.Send, contentDescription = "Telegram", tint = secondaryColor)
                                            Spacer(modifier = Modifier.height(4.dp))
                                            Text("Telegram", style = MaterialTheme.typography.labelMedium, color = textColor)
                                        }
                                    }
                                    
                                    Box(
                                        modifier = Modifier
                                            .weight(1f)
                                            .clip(RoundedCornerShape(8.dp))
                                            .background(if (isDark) Color(0xFF1E2022) else Color(0xFFE0E0E0))
                                            .clickable { }
                                            .padding(16.dp),
                                        contentAlignment = Alignment.Center
                                    ) {
                                        Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                            Icon(Icons.Default.Chat, contentDescription = "WhatsApp", tint = primaryColor)
                                            Spacer(modifier = Modifier.height(4.dp))
                                            Text("WhatsApp", style = MaterialTheme.typography.labelMedium, color = textColor)
                                        }
                                    }
                                }
                                
                                Button(
                                    onClick = { },
                                    modifier = Modifier.fillMaxWidth().height(48.dp),
                                    colors = ButtonDefaults.buttonColors(containerColor = primaryColor, contentColor = Color(0xFF003829)),
                                    shape = RoundedCornerShape(8.dp)
                                ) {
                                    Icon(Icons.Default.Call, contentDescription = "Call")
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text("+251 911 234 567", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                }
                            }
                        }
                    }
                } else if (selectedTab == 1) {
                    // Reviews Tab
                    Column(
                        verticalArrangement = Arrangement.spacedBy(32.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        // Rating Summary Card
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(16.dp))
                                .background(surfaceColor)
                                .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(16.dp))
                                .padding(24.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.spacedBy(24.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                // Average Score Left
                                Column(
                                    horizontalAlignment = Alignment.CenterHorizontally,
                                    modifier = Modifier.weight(1f)
                                ) {
                                    Text(
                                        text = "4.9",
                                        style = MaterialTheme.typography.displayMedium.copy(
                                            fontWeight = FontWeight.ExtraBold,
                                            color = secondaryColor,
                                            fontSize = 48.sp
                                        )
                                    )
                                    Row(
                                        horizontalArrangement = Arrangement.spacedBy(2.dp),
                                        modifier = Modifier.padding(vertical = 4.dp)
                                    ) {
                                        repeat(5) { index ->
                                            Icon(
                                                imageVector = if (index < 4) Icons.Default.Star else Icons.Default.StarHalf,
                                                contentDescription = null,
                                                tint = secondaryColor,
                                                modifier = Modifier.size(18.dp)
                                            )
                                        }
                                    }
                                    Text(
                                        text = "Based on 128 verified reviews",
                                        style = MaterialTheme.typography.bodyMedium.copy(
                                            fontSize = 11.sp,
                                            color = subTextColor,
                                            textAlign = TextAlign.Center
                                        )
                                    )
                                }

                                // Stars distribution bar Right
                                Column(
                                    verticalArrangement = Arrangement.spacedBy(6.dp),
                                    modifier = Modifier.weight(1.2f)
                                ) {
                                    val distributions = listOf(
                                        5 to 0.85f,
                                        4 to 0.10f,
                                        3 to 0.03f,
                                        2 to 0.01f,
                                        1 to 0.01f
                                    )
                                    distributions.forEach { (starCount, pct) ->
                                        Row(
                                            verticalAlignment = Alignment.CenterVertically,
                                            horizontalArrangement = Arrangement.spacedBy(8.dp),
                                            modifier = Modifier.fillMaxWidth()
                                        ) {
                                            Text(
                                                text = "$starCount",
                                                style = MaterialTheme.typography.labelMedium.copy(
                                                    fontWeight = FontWeight.Bold,
                                                    color = textColor
                                                ),
                                                modifier = Modifier.width(10.dp)
                                            )
                                            Box(
                                                modifier = Modifier
                                                    .weight(1f)
                                                    .height(8.dp)
                                                    .clip(CircleShape)
                                                    .background(if (isDark) Color(0xFF333537) else Color(0xFFD4D4D4))
                                            ) {
                                                Box(
                                                    modifier = Modifier
                                                        .fillMaxHeight()
                                                        .fillMaxWidth(pct)
                                                        .clip(CircleShape)
                                                        .background(primaryColor)
                                                )
                                            }
                                            Text(
                                                text = "${(pct * 100).toInt()}%",
                                                style = MaterialTheme.typography.labelSmall.copy(
                                                    fontSize = 10.sp,
                                                    color = subTextColor
                                                ),
                                                modifier = Modifier.width(26.dp)
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        // Share experience / Write review Card
                        Column(
                            verticalArrangement = Arrangement.spacedBy(16.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Text(
                                text = "Share your experience",
                                style = MaterialTheme.typography.titleLarge.copy(
                                    fontWeight = FontWeight.Bold,
                                    color = textColor
                                )
                            )

                            Box(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(16.dp))
                                    .background(surfaceColor)
                                    .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(16.dp))
                                    .padding(24.dp)
                            ) {
                                var userRating by remember { mutableStateOf(5) }
                                var userFeedback by remember { mutableStateOf("") }
                                var userReviewerName by remember { mutableStateOf("") }
                                var showSuccessBadge by remember { mutableStateOf(false) }

                                Column(
                                    verticalArrangement = Arrangement.spacedBy(16.dp),
                                    horizontalAlignment = Alignment.CenterHorizontally
                                ) {
                                    Text(
                                        text = "Rate your visit",
                                        style = MaterialTheme.typography.labelLarge.copy(color = subTextColor)
                                    )

                                    // Interactively clickable 5 stars
                                    Row(
                                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                                        verticalAlignment = Alignment.CenterVertically
                                    ) {
                                        for (i in 1..5) {
                                            Box(
                                                modifier = Modifier
                                                    .size(40.dp)
                                                    .clickable { userRating = i },
                                                contentAlignment = Alignment.Center
                                            ) {
                                                Icon(
                                                    imageVector = if (i <= userRating) Icons.Default.Star else Icons.Default.StarBorder,
                                                    contentDescription = "Rate $i stars",
                                                    tint = if (i <= userRating) secondaryColor else subTextColor.copy(alpha = 0.5f),
                                                    modifier = Modifier.size(36.dp)
                                                )
                                            }
                                        }
                                    }

                                    // Name input
                                    OutlinedTextField(
                                        value = userReviewerName,
                                        onValueChange = { userReviewerName = it },
                                        placeholder = { Text("Your name (optional)") },
                                        singleLine = true,
                                        modifier = Modifier.fillMaxWidth(),
                                        colors = OutlinedTextFieldDefaults.colors(
                                            focusedBorderColor = primaryColor,
                                            unfocusedBorderColor = subTextColor.copy(alpha = 0.3f),
                                            focusedTextColor = textColor,
                                            unfocusedTextColor = textColor,
                                            cursorColor = primaryColor
                                        ),
                                        shape = RoundedCornerShape(12.dp)
                                    )

                                    // Feedback TextInput
                                    OutlinedTextField(
                                        value = userFeedback,
                                        onValueChange = { userFeedback = it },
                                        placeholder = { Text("How was the food and atmosphere?") },
                                        modifier = Modifier.fillMaxWidth().height(120.dp),
                                        colors = OutlinedTextFieldDefaults.colors(
                                            focusedBorderColor = primaryColor,
                                            unfocusedBorderColor = subTextColor.copy(alpha = 0.3f),
                                            focusedTextColor = textColor,
                                            unfocusedTextColor = textColor,
                                            cursorColor = primaryColor
                                        ),
                                        shape = RoundedCornerShape(12.dp)
                                    )

                                    if (showSuccessBadge) {
                                        Box(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .background(primaryColor.copy(alpha = 0.15f), RoundedCornerShape(8.dp))
                                                .border(1.dp, primaryColor.copy(alpha = 0.3f), RoundedCornerShape(8.dp))
                                                .padding(12.dp),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Row(verticalAlignment = Alignment.CenterVertically) {
                                                Icon(Icons.Default.Check, contentDescription = "Success", tint = primaryColor, modifier = Modifier.size(16.dp))
                                                Spacer(modifier = Modifier.width(8.dp))
                                                Text("Review posted successfully! Thank you.", color = primaryColor, style = MaterialTheme.typography.labelMedium)
                                            }
                                        }
                                    }

                                    Button(
                                        onClick = {
                                            if (userFeedback.isNotBlank()) {
                                                viewModel.submitReview(
                                                    shopId = "habesha_excellence",
                                                    rating = userRating,
                                                    feedback = userFeedback,
                                                    name = userReviewerName
                                                )
                                                userFeedback = ""
                                                userReviewerName = ""
                                                showSuccessBadge = true
                                            }
                                        },
                                        modifier = Modifier.fillMaxWidth().height(56.dp),
                                        colors = ButtonDefaults.buttonColors(
                                            containerColor = primaryColor,
                                            contentColor = Color(0xFF003829)
                                        ),
                                        shape = RoundedCornerShape(12.dp)
                                    ) {
                                        Text("Post Review", fontWeight = FontWeight.Bold, fontSize = 16.sp)
                                    }
                                }
                            }
                        }

                        // All Reviews Header + list
                        Column(
                            verticalArrangement = Arrangement.spacedBy(20.dp),
                            modifier = Modifier.fillMaxWidth()
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalArrangement = Arrangement.SpaceBetween,
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Text(
                                    text = "All Reviews",
                                    style = MaterialTheme.typography.headlineSmall.copy(
                                        fontWeight = FontWeight.Bold,
                                        color = textColor
                                    )
                                )
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                                ) {
                                    Text("Sort by: Newest", color = primaryColor, style = MaterialTheme.typography.labelLarge)
                                    Icon(Icons.Default.ExpandMore, contentDescription = null, tint = primaryColor)
                                }
                            }

                            // Dynamic reviews list
                            val filteredReviews = viewModel.shopReviews.filter { it.shopId == "habesha_excellence" }
                            val userHelpfulClicked = remember { mutableStateMapOf<String, Boolean>() }
                            val helpfulCounts = remember { mutableStateMapOf("1" to 12, "2" to 4) }

                            Column(
                                verticalArrangement = Arrangement.spacedBy(24.dp),
                                modifier = Modifier.fillMaxWidth()
                            ) {
                                filteredReviews.asReversed().forEach { review ->
                                    val isUserAdded = review.id != "1" && review.id != "2"
                                    Column(
                                        verticalArrangement = Arrangement.spacedBy(12.dp),
                                        modifier = Modifier
                                            .fillMaxWidth()
                                            .drawBehind {
                                                // Border-t separator alternative
                                                val strokeWidth = 1.dp.toPx()
                                                val y = 0f
                                                drawLine(
                                                    color = textColor.copy(alpha = 0.08f),
                                                    start = Offset(0f, y),
                                                    end = Offset(size.width, y),
                                                    strokeWidth = strokeWidth
                                                )
                                            }
                                            .padding(top = 16.dp)
                                    ) {
                                        Row(
                                            modifier = Modifier.fillMaxWidth(),
                                            horizontalArrangement = Arrangement.SpaceBetween,
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            Row(
                                                horizontalArrangement = Arrangement.spacedBy(12.dp),
                                                verticalAlignment = Alignment.CenterVertically
                                            ) {
                                                // Avatar
                                                Box(
                                                    modifier = Modifier
                                                        .size(48.dp)
                                                        .clip(CircleShape)
                                                        .background(if (isDark) Color(0xFF282A2C) else Color(0xFFE2E2E5)),
                                                    contentAlignment = Alignment.Center
                                                ) {
                                                    // Display clean letter initials
                                                    val initial = review.reviewerName.firstOrNull()?.toString()?.uppercase() ?: "A"
                                                    Text(
                                                        text = initial,
                                                        style = MaterialTheme.typography.titleMedium.copy(
                                                            fontWeight = FontWeight.Bold,
                                                            color = primaryColor
                                                        )
                                                    )
                                                }

                                                // Name and Date
                                                Column {
                                                    Text(
                                                        text = review.reviewerName,
                                                        style = MaterialTheme.typography.labelLarge.copy(
                                                            fontWeight = FontWeight.Bold,
                                                            color = textColor
                                                        )
                                                    )
                                                    Text(
                                                        text = if (isUserAdded) "Just now" else if (review.id == "1") "2 days ago" else "1 week ago",
                                                        style = MaterialTheme.typography.labelSmall.copy(color = subTextColor)
                                                    )
                                                }
                                            }

                                            // Rating stars
                                            Row(horizontalArrangement = Arrangement.spacedBy(2.dp)) {
                                                repeat(5) { starIdx ->
                                                    Icon(
                                                        imageVector = Icons.Default.Star,
                                                        contentDescription = null,
                                                        tint = if (starIdx < review.rating) secondaryColor else subTextColor.copy(alpha = 0.2f),
                                                        modifier = Modifier.size(14.dp)
                                                    )
                                                }
                                            }
                                        }

                                        Text(
                                            text = review.feedback,
                                            style = MaterialTheme.typography.bodyLarge.copy(lineHeight = 24.sp),
                                            color = subTextColor
                                        )

                                        // Helpful button
                                        val clicked = userHelpfulClicked[review.id] ?: false
                                        val baseCount = helpfulCounts[review.id] ?: 0
                                        val displayCount = if (clicked) baseCount + 1 else baseCount

                                        Row(
                                            verticalAlignment = Alignment.CenterVertically,
                                            modifier = Modifier.padding(top = 4.dp)
                                        ) {
                                            Box(
                                                modifier = Modifier
                                                    .border(
                                                        BorderStroke(
                                                            1.dp,
                                                            if (clicked) primaryColor else textColor.copy(alpha = 0.1f)
                                                        ),
                                                        CircleShape
                                                    )
                                                    .background(
                                                        if (clicked) primaryColor.copy(alpha = 0.1f) else Color.Transparent,
                                                        CircleShape
                                                    )
                                                    .clickable {
                                                        userHelpfulClicked[review.id] = !clicked
                                                    }
                                                    .padding(horizontal = 16.dp, vertical = 8.dp)
                                            ) {
                                                Row(
                                                    verticalAlignment = Alignment.CenterVertically,
                                                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                                                ) {
                                                    Icon(
                                                        imageVector = Icons.Default.ThumbUp,
                                                        contentDescription = "Helpful",
                                                        tint = if (clicked) primaryColor else subTextColor,
                                                        modifier = Modifier.size(14.dp)
                                                    )
                                                    Text(
                                                        text = "Helpful ($displayCount)",
                                                        style = MaterialTheme.typography.labelMedium.copy(
                                                            color = if (clicked) primaryColor else subTextColor,
                                                            fontWeight = FontWeight.SemiBold
                                                        )
                                                    )
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            Button(
                                onClick = { },
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(top = 16.dp),
                                colors = ButtonDefaults.outlinedButtonColors(
                                    contentColor = primaryColor
                                ),
                                border = BorderStroke(1.dp, primaryColor.copy(alpha = 0.2f)),
                                shape = RoundedCornerShape(12.dp)
                            ) {
                                Text(
                                    "View All 128 Reviews",
                                    fontWeight = FontWeight.Bold,
                                    modifier = Modifier.padding(vertical = 4.dp)
                                )
                            }
                        }
                    }
                } else {
                    // Location Map Tab
                    Column(
                        verticalArrangement = Arrangement.spacedBy(24.dp),
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        Text(
                            text = "Location & Directions",
                            style = MaterialTheme.typography.titleLarge.copy(
                                fontWeight = FontWeight.Bold,
                                color = textColor
                            )
                        )

                        // Map placeholder card
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .height(220.dp)
                                .clip(RoundedCornerShape(16.dp))
                                .background(if (isDark) Color(0xFF1B1D1F) else Color(0xFFE5E7EB))
                                .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(16.dp))
                        ) {
                            Canvas(modifier = Modifier.fillMaxSize()) {
                                drawRect(
                                    brush = Brush.radialGradient(
                                        colors = if (isDark) listOf(Color(0xFF233831), Color(0xFF121416)) else listOf(Color(0xFFE2F0EA), Color(0xFFF0F0F0)),
                                        center = center,
                                        radius = size.maxDimension
                                    )
                                )
                            }
                            
                            // Visual marker
                            Box(
                                modifier = Modifier
                                    .align(Alignment.Center)
                                    .offset(y = (-10).dp)
                            ) {
                                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                    Icon(
                                        imageVector = Icons.Default.LocationOn,
                                        contentDescription = "Pin",
                                        tint = secondaryColor,
                                        modifier = Modifier.size(40.dp)
                                    )
                                    Box(
                                        modifier = Modifier
                                            .size(8.dp)
                                            .background(Color.Black.copy(alpha = 0.2f), CircleShape)
                                    )
                                }
                            }

                            // Coordinates badge
                            Box(
                                modifier = Modifier
                                    .align(Alignment.BottomEnd)
                                    .padding(12.dp)
                                    .background(surfaceColor, RoundedCornerShape(8.dp))
                                    .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(8.dp))
                                    .padding(horizontal = 10.dp, vertical = 6.dp)
                            ) {
                                Text(
                                    "9.0125° N, 38.7597° E",
                                    color = primaryColor,
                                    style = MaterialTheme.typography.labelSmall
                                )
                            }
                        }

                        // Detailed Location Info
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(12.dp))
                                .background(surfaceColor)
                                .border(1.dp, Color.White.copy(alpha = 0.05f), RoundedCornerShape(12.dp))
                                .padding(20.dp)
                        ) {
                            Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Icon(Icons.Default.Map, contentDescription = "Map Icon", tint = primaryColor)
                                    Spacer(modifier = Modifier.width(8.dp))
                                    Text(
                                        "Address Details",
                                        style = MaterialTheme.typography.titleMedium.copy(
                                            color = primaryColor,
                                            fontWeight = FontWeight.SemiBold
                                        )
                                    )
                                }

                                Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                    Text(
                                        "Bole Sub-city, Street 18, Building A",
                                        color = textColor,
                                        fontWeight = FontWeight.Bold,
                                        style = MaterialTheme.typography.bodyLarge
                                    )
                                    Text(
                                        "Addis Ababa, Ethiopia (Behind Edna Mall, near Friendship Hypermarket)",
                                        color = subTextColor,
                                        style = MaterialTheme.typography.bodyMedium
                                    )
                                }

                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                                ) {
                                    Button(
                                        onClick = { },
                                        modifier = Modifier.weight(1f).height(48.dp),
                                        colors = ButtonDefaults.buttonColors(
                                            containerColor = primaryColor,
                                            contentColor = Color(0xFF003829)
                                        ),
                                        shape = RoundedCornerShape(8.dp)
                                    ) {
                                        Icon(Icons.Default.Navigation, contentDescription = "Navigate")
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text("Directions", fontWeight = FontWeight.Bold)
                                    }

                                    Button(
                                        onClick = { },
                                        modifier = Modifier.weight(1f).height(48.dp),
                                        colors = ButtonDefaults.outlinedButtonColors(
                                            contentColor = primaryColor
                                        ),
                                        border = BorderStroke(1.dp, primaryColor.copy(alpha = 0.3f)),
                                        shape = RoundedCornerShape(8.dp)
                                    ) {
                                        Icon(Icons.Default.ContentCopy, contentDescription = "Copy Address")
                                        Spacer(modifier = Modifier.width(8.dp))
                                        Text("Copy", fontWeight = FontWeight.Bold)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
