package com.example.data.local

import android.content.Context
import androidx.room.*
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

@Entity(tableName = "businesses")
data class Business(
    @PrimaryKey(autoGenerate = true) val id: Int = 0,
    val name: String,
    val description: String,
    val category: String,
    val ownerName: String,
    val phoneNumber: String,
    val scheduleSummary: String, // String representation of active days and timings
    val paymentMethods: String, // Comma-separated list, e.g., "Telebirr,CBE Birr"
    val latitude: Double,
    val longitude: Double,
    val landmark: String,
    val telegramLink: String,
    val timestamp: Long = System.currentTimeMillis()
)

@Dao
interface BusinessDao {
    @Query("SELECT * FROM businesses ORDER BY timestamp DESC")
    fun getAllBusinesses(): Flow<List<Business>>

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun insertBusiness(business: Business)

    @Query("DELETE FROM businesses")
    suspend fun clearAll()
}

@Database(entities = [Business::class], version = 1, exportSchema = false)
abstract class BusinessDatabase : RoomDatabase() {
    abstract fun businessDao(): BusinessDao

    companion object {
        @Volatile
        private var INSTANCE: BusinessDatabase? = null

        fun getDatabase(context: Context): BusinessDatabase {
            return INSTANCE ?: synchronized(this) {
                val instance = Room.databaseBuilder(
                    context.applicationContext,
                    BusinessDatabase::class.java,
                    "habesha_business_directory_db"
                )
                .fallbackToDestructiveMigration()
                .build()
                INSTANCE = instance
                instance
            }
        }
    }
}

class BusinessRepository(private val businessDao: BusinessDao) {
    val allBusinesses: Flow<List<Business>> = businessDao.getAllBusinesses()

    private val _isNetworkConnected = MutableStateFlow(true)
    val isNetworkConnected: StateFlow<Boolean> = _isNetworkConnected.asStateFlow()

    fun setNetworkConnected(connected: Boolean) {
        _isNetworkConnected.value = connected
    }

    suspend fun insert(business: Business) {
        businessDao.insertBusiness(business)
    }

    suspend fun clear() {
        businessDao.clearAll()
    }
}
