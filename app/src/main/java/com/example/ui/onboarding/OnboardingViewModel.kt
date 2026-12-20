package com.example.ui.onboarding

import android.app.Application
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.example.data.local.Business
import com.example.data.local.BusinessDatabase
import com.example.data.local.BusinessRepository
import com.example.data.localization.AppLanguage
import com.example.data.localization.LanguageManager
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

enum class UserRole {
    CUSTOMER, SHOP_OWNER, UNDEFINED
}

sealed class OnboardingStep {
    object Welcome : OnboardingStep()
    object SignIn : OnboardingStep()
    object HomePage : OnboardingStep()
    object Dashboard : OnboardingStep()
    object ShopManagement : OnboardingStep()
    object ReviewManagement : OnboardingStep()
    object AddShop : OnboardingStep()
    object BusinessHours : OnboardingStep()
    object SavedSpots : OnboardingStep()
    object BusinessDetails : OnboardingStep()
}

data class DaySchedule(
    val dayNameEnglish: String,
    val dayNameAmharic: String,
    val dayNameOromoo: String,
    var isOpen: Boolean = true,
    var openTime: String = "08:00",
    var closeTime: String = "20:00"
)

data class ShopReview(
    val id: String,
    val shopId: String,
    val rating: Int,
    val feedback: String,
    val reviewerName: String,
    val timestamp: Long = System.currentTimeMillis()
)

class OnboardingViewModel(application: Application) : AndroidViewModel(application) {

    private val repository: BusinessRepository

    // Global application theme preference state
    var isDarkMode by mutableStateOf(false)

    // Bookmarking system tracking set of favorite shop IDs
    var favoriteShopIds by mutableStateOf(setOf<String>())

    // Dynamically updated user reviews list
    val shopReviews = mutableStateListOf<ShopReview>()

    init {
        val database = BusinessDatabase.getDatabase(application)
        repository = BusinessRepository(database.businessDao())

        // Default to system UI mode theme setting
        val uiMode = application.resources.configuration.uiMode and android.content.res.Configuration.UI_MODE_NIGHT_MASK
        isDarkMode = uiMode == android.content.res.Configuration.UI_MODE_NIGHT_YES

        seedSampleReviews()
    }

    private fun seedSampleReviews() {
        shopReviews.addAll(
            listOf(
                ShopReview("1", "habesha_excellence", 5, "The coffee and atmosphere were incredible. A true Ethiopian experience. The jebena coffee service is handled with so much grace and respect for tradition. Truly top-tier service.", "Selamawit T."),
                ShopReview("2", "habesha_excellence", 4, "Perfect spot for business meetings. Quiet, elegant, and the snacks are authentic and delicious. Highly recommended for anyone looking for a premium experience in Addis.", "Dawit B."),
                ShopReview("3", "2", 5, "The absolute best traditional coffee in Addis! / በጣም የሚገርም ቡና!", "Chala"),
                ShopReview("4", "3", 4, "Got all the construction tools I needed quickly.", "Dawit")
            )
        )
    }

    fun toggleFavorite(businessId: String) {
        favoriteShopIds = if (favoriteShopIds.contains(businessId)) {
            favoriteShopIds - businessId
        } else {
            favoriteShopIds + businessId
        }
    }

    fun submitReview(shopId: String, rating: Int, feedback: String, name: String) {
        val newReview = ShopReview(
            id = java.util.UUID.randomUUID().toString(),
            shopId = shopId,
            rating = rating,
            feedback = feedback,
            reviewerName = name.ifBlank { "Anonymous Merchant" }
        )
        shopReviews.add(newReview)
    }

    // Expose network connectivity status flow from repository
    val isNetworkConnected: StateFlow<Boolean> get() = repository.isNetworkConnected

    fun checkNetworkConnection() {
        viewModelScope.launch {
            kotlinx.coroutines.delay(1000) // Beautiful 1s simulation delay
            repository.setNetworkConnected(true)
        }
    }

    fun setNetworkConnectedStatus(isConnected: Boolean) {
        repository.setNetworkConnected(isConnected)
    }

    // Expose Room offline-first cached directory list for immediate discovery view
    val cachedBusinesses: StateFlow<List<Business>> = repository.allBusinesses
        .stateIn(
            scope = viewModelScope,
            started = SharingStarted.WhileSubscribed(5000),
            initialValue = emptyList()
        )

    // Current screen navigation state
    var currentStep by mutableStateOf<OnboardingStep>(OnboardingStep.Welcome)
        private set

    // Selected user role
    var selectedRole by mutableStateOf(UserRole.UNDEFINED)

    // --- SCREEN B: CUSTOMER PROFILE STATE ---
    var customerFullName by mutableStateOf("")
    var customerPhone by mutableStateOf("")
    var isLocationPermissionGranted by mutableStateOf(false)
    var showDiscoveryView by mutableStateOf(false)

    // --- SEARCH ENGINE STATES ---
    enum class SortOption {
        NEAREST, HIGHEST_RATED, FAVORITES_ONLY
    }
    var sortBy by mutableStateOf(SortOption.NEAREST)
    var searchQuery by mutableStateOf("")
    var isSearchActive by mutableStateOf(false)
    var filteredSuggestions by mutableStateOf<List<String>>(
        listOf("Cafe / ካፌ", "Sook / ሱቅ", "Pharmacy / ፋርማሲ", "Hardware / ኮንስትራክሽን", "Hotel / ሆቴል")
    )

    private val trendingSuggestions = listOf(
        "Cafe / ካፌ",
        "Sook / ሱቅ",
        "Pharmacy / ፋርማሲ",
        "Hardware / ኮንስትራክሽን",
        "Hotel / ሆቴል"
    )

    fun updateSearchQuery(query: String) {
        searchQuery = query
        filteredSuggestions = if (query.isBlank()) {
            trendingSuggestions
        } else {
            trendingSuggestions.filter { suggestion ->
                suggestion.contains(query, ignoreCase = true)
            }
        }
    }

    // --- SCREEN C: SHOP OWNER STEP 1 STATE ---
    var businessName by mutableStateOf("")
    var businessDescription by mutableStateOf("")
    var businessCategory by mutableStateOf("") // Sook, Pharmacy, Cafe, Hotel, Hardware
    var storefrontPhotoPath by mutableStateOf("") // Coil integration path (Uri)

    // --- SCREEN D: SHOP OWNER STEP 2 STATE ---
    // Mon-Sun operating schedule map
    val weeklySchedule = mutableStateListOf(
        DaySchedule("Monday", "ሰኞ", "Wiixata", isOpen = true, "08:00", "20:00"),
        DaySchedule("Tuesday", "ማክሰኞ", "Kibxata", isOpen = true, "08:00", "20:00"),
        DaySchedule("Wednesday", "ረቡዕ", "Roobii", isOpen = true, "08:00", "20:00"),
        DaySchedule("Thursday", "ሐሙስ", "Kamisa", isOpen = true, "08:00", "20:00"),
        DaySchedule("Friday", "አርብ", "Jimaata", isOpen = true, "08:00", "22:00"),
        DaySchedule("Saturday", "ቅዳሜ", "Sanbata", isOpen = true, "09:00", "22:00"),
        DaySchedule("Sunday", "እሁድ", "Dilbata", isOpen = false, "10:00", "18:00")
    )

    // Checklist payment options
    var payTelebirr by mutableStateOf(true)
    var payCbeBirr by mutableStateOf(true)
    var payMPesa by mutableStateOf(false)
    var payCash by mutableStateOf(true)

    // --- SCREEN E: SHOP OWNER STEP 3 STATE ---
    var mapLatitude by mutableStateOf(9.0192) // Addis Ababa Lat
    var mapLongitude by mutableStateOf(38.7525) // Addis Ababa Long
    var landmarkReferences by mutableStateOf("")
    var telegramChannelLink by mutableStateOf("")

    // Success overlay state
    var showSuccessOverlay by mutableStateOf(false)

    // Navigation and Backstack Simulator
    private val backStack = mutableListOf<OnboardingStep>()

    fun navigateTo(step: OnboardingStep) {
        backStack.add(currentStep)
        currentStep = step
    }

    fun navigateBack(): Boolean {
        if (backStack.isNotEmpty()) {
            currentStep = backStack.removeAt(backStack.size - 1)
            return true
        }
        return false
    }

    // Locale settings toggle proxy
    fun toggleLanguage(lang: AppLanguage) {
        LanguageManager.setLanguage(lang)
    }

    // Phone validation for Customer +251 (expecting input starting with 9 or 7, total 9 digits)
    fun isPhoneValid(phone: String): Boolean {
        // Strict local 9-digit validation (starting with 9 or 7)
        val cleanPhone = phone.trim().replace(" ", "").replace("-", "")
        return cleanPhone.length == 9 && (cleanPhone.startsWith("9") || cleanPhone.startsWith("7"))
    }

    // Complete Synchronization & Room database persistence
    fun saveBusinessToLocalDb(onComplete: () -> Unit) {
        val scheduleSummarySb = StringBuilder()
        weeklySchedule.forEach {
            if (it.isOpen) {
                scheduleSummarySb.append("${it.dayNameEnglish.substring(0, 3)}: ${it.openTime}-${it.closeTime}, ")
            } else {
                scheduleSummarySb.append("${it.dayNameEnglish.substring(0, 3)}: Closed, ")
            }
        }
        var scheduleStr = scheduleSummarySb.toString()
        if (scheduleStr.endsWith(", ")) {
            scheduleStr = scheduleStr.substring(0, scheduleStr.length - 2)
        }

        val paymentsSb = StringBuilder()
        if (payTelebirr) paymentsSb.append("Telebirr, ")
        if (payCbeBirr) paymentsSb.append("CBE Birr, ")
        if (payMPesa) paymentsSb.append("M-Pesa, ")
        if (payCash) paymentsSb.append("Cash, ")
        var paymentsStr = paymentsSb.toString()
        if (paymentsStr.endsWith(", ")) {
            paymentsStr = paymentsStr.substring(0, paymentsStr.length - 2)
        }

        val businessRecord = Business(
            name = businessName,
            description = businessDescription,
            category = businessCategory,
            ownerName = "Shop Owner Account",
            phoneNumber = "911223344", // Mock default or custom
            scheduleSummary = scheduleStr,
            paymentMethods = paymentsStr,
            latitude = mapLatitude,
            longitude = mapLongitude,
            landmark = landmarkReferences,
            telegramLink = telegramChannelLink
        )

        viewModelScope.launch {
            repository.insert(businessRecord)
            showSuccessOverlay = true
            onComplete()
        }
    }

    // Optional cache clearing for test/re-sync purposes
    fun clearCache() {
        viewModelScope.launch {
            repository.clear()
        }
    }

    // Seed mock data for rich demonstration of offline cache reading capabilities
    fun seedSampleDataIfEmpty() {
        viewModelScope.launch {
            // Check if already seeded as Flow compiles
            // We can seed standard cafes, soks if empty to demonstrate Offline persistence on first start
            val mockBusinesses = listOf(
                Business(
                    name = "Bole Sook & Pharmacy / ቦሌ ሱቅ",
                    description = "Vast selection of essential commodities, baby foods, high-quality prescription pharmaceuticals, and local spices.",
                    category = "Pharmacy / ፋርማሲ",
                    ownerName = "Abebe Kebede",
                    phoneNumber = "912345678",
                    scheduleSummary = "Mon-Sat: 08:00-22:00, Sun: 10:00-18:00",
                    paymentMethods = "Telebirr, CBE Birr, Cash",
                    latitude = 9.0012,
                    longitude = 38.7844,
                    landmark = "Next to Bole Medhanialem Church",
                    telegramLink = "t.me/boledirectory"
                ),
                Business(
                    name = "Haji Cafe / ሐጂ ካፌ",
                    description = "Traditional freshly roasted Ethiopian Bunna (coffee) with high-end cultural Macchiato & fresh Shola milk.",
                    category = "Cafe / ካፌ",
                    ownerName = "Haji Mohammed",
                    phoneNumber = "971223344",
                    scheduleSummary = "Mon-Sun: 06:00-21:00",
                    paymentMethods = "Telebirr, Cash",
                    latitude = 9.0233,
                    longitude = 38.7451,
                    landmark = "Adjacent to Mercer Mall, Piazza",
                    telegramLink = "t.me/hajitraditional"
                ),
                Business(
                    name = "Gerji Hardware / ኮንስትራክሽን",
                    description = "Complete line of construction scaffolding, metal wiring, cement mixers, and local steel tools.",
                    category = "Hardware / ኮንስትራክሽን",
                    ownerName = "Tefera Worku",
                    phoneNumber = "911883344",
                    scheduleSummary = "Mon-Fri: 08:00-18:00, Sat: 08:00-13:00",
                    paymentMethods = "CBE Birr, Cash",
                    latitude = 9.0115,
                    longitude = 38.7990,
                    landmark = "Gerji Imperial road, opposite Total Energies",
                    telegramLink = ""
                )
            )

            // Insert mock businesses if there are none
            cachedBusinesses.value.let { list ->
                if (list.isEmpty()) {
                    mockBusinesses.forEach {
                        repository.insert(it)
                    }
                }
            }
        }
    }
}
