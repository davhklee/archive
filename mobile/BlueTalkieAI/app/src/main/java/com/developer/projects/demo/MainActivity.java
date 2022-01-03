package com.developer.projects.demo;

import android.Manifest;
import android.app.Activity;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothManager;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.widget.EditText;
import android.widget.SeekBar;
import android.widget.TextView;

import androidx.activity.EdgeToEdge;
import androidx.activity.result.ActivityResult;
import androidx.activity.result.ActivityResultCallback;
import androidx.activity.result.ActivityResultLauncher;
import androidx.activity.result.contract.ActivityResultContracts;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.core.graphics.Insets;
import androidx.core.view.ViewCompat;
import androidx.core.view.WindowInsetsCompat;

public class MainActivity extends AppCompatActivity {

    private ActivityResultLauncher<Intent> bluetoothEnableLauncher;
    private BluetoothManager mBluetoothManager = null;
    private BluetoothAdapter mBluetoothAdapter = null;

    private void initBT() {
        //request permission
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.BLUETOOTH_CONNECT) != PackageManager.PERMISSION_GRANTED) {
            // Permission is not granted, request it from the user
            ActivityCompat.requestPermissions(
                    (Activity) this, // Cast context to Activity if it isn't already
                    new String[]{
                            Manifest.permission.BLUETOOTH_CONNECT,
                            Manifest.permission.BLUETOOTH_ADVERTISE,
                            Manifest.permission.BLUETOOTH_SCAN
                    },
                    REQUEST_BLUETOOTH_PERMISSIONS
            );
        }

        //enable bluetooth
        mBluetoothManager = getSystemService(BluetoothManager.class);
        mBluetoothAdapter = mBluetoothManager.getAdapter();
        if (mBluetoothAdapter != null) {
            //bluetooth is available
            if (!mBluetoothAdapter.isEnabled()) {
                bluetoothEnableLauncher = registerForActivityResult(
                        new ActivityResultContracts.StartActivityForResult(),
                        new ActivityResultCallback<ActivityResult>() {
                            @Override
                            public void onActivityResult(ActivityResult result) {
                                if (result.getResultCode() == Activity.RESULT_OK) {
                                    Intent data = result.getData();
                                    if (data != null) {
                                        String status = data.getStringExtra("PAYMENT_STATUS");
                                    }
                                } else if (result.getResultCode() == Activity.RESULT_CANCELED) {
                                }
                            }
                        }
                );

                Intent enableBtIntent = new Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE);
                bluetoothEnableLauncher.launch(enableBtIntent);
                //startActivityForResult(enableBtIntent, 1);

            }
        }
    }

    private static final int INIT_TIP_PERCENT = 15;
    private static final int REQUEST_BLUETOOTH_PERMISSIONS = 1;

    private EditText baseAmount = null;
    private SeekBar tipSeekBar = null;
    private TextView tipPercent = null;
    private TextView tipAmount = null;
    private TextView totalAmount = null;


    private void computeTipAndTotal() {
        double base = Double.parseDouble(baseAmount.getText().toString());
        double pct = tipSeekBar.getProgress();
        double tip = base * pct / 100;
        double total = base + tip;

        tipAmount.setText(String.valueOf(tip));
        totalAmount.setText(String.valueOf(total));
    }


    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        EdgeToEdge.enable(this);
        setContentView(R.layout.activity_main);

        initBT();

        baseAmount = findViewById(R.id.tvBaseAmount);
        tipSeekBar = findViewById(R.id.skTipPercent);
        tipPercent = findViewById(R.id.tvTipPercentLabel);
        tipAmount = findViewById(R.id.tvTipAmount);
        totalAmount = findViewById(R.id.tvTotalAmount);

        tipSeekBar.setProgress(INIT_TIP_PERCENT);
        tipPercent.setText(String.valueOf(INIT_TIP_PERCENT));

        tipSeekBar.setOnSeekBarChangeListener(new SeekBar.OnSeekBarChangeListener() {
            @Override
            public void onProgressChanged(SeekBar seekBar, int progress, boolean fromUser) {
                tipPercent.setText(String.valueOf(progress));
                computeTipAndTotal();
            }

            @Override
            public void onStartTrackingTouch(SeekBar seekBar) {
            }

            @Override
            public void onStopTrackingTouch(SeekBar seekBar) {
            }
        });

        baseAmount.addTextChangedListener(new TextWatcher() {
            @Override
            public void afterTextChanged(Editable s) {
                computeTipAndTotal();
            }

            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
            }
        });

        ViewCompat.setOnApplyWindowInsetsListener(findViewById(R.id.main), (v, insets) -> {
            Insets systemBars = insets.getInsets(WindowInsetsCompat.Type.systemBars());
            v.setPadding(systemBars.left, systemBars.top, systemBars.right, systemBars.bottom);
            return insets;
        });
    }
}