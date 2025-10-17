#include <stdio.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>

#define SAMPLING_RATE 48000
#define INITIAL_FREQ 60
#define FINAL_FREQ 2000

//#define BYTEWISE

#define SAMPLE_MAX_VALUE 0x7fffff

typedef unsigned char byte;

int getTwosComplement(int x) {
    int y = x & 0xffffff;   // Keep only the bottom 6 nibbles.
    return (~y + 1) & 0xffffff;  // Invert all bits and add 1.
}

byte computeChecksum(int x) {
    byte * ptr = (byte *)&x;    // Get the lsb
    return ~(*ptr) + 1;
}

int main(void) {
    int samplingPeriodMicroseconds = 1000000 / SAMPLING_RATE;

    int qty_samples = 2 * SAMPLING_RATE;    // 7 seconds.

    char * filename = "sweep.hex";
    
    FILE * fp = fopen(filename, "w");
 
    fprintf(fp, "");    // Clear the contents of the existing file

    fclose(fp);

    fp = fopen(filename, "a");  // Prepare the file to have content appended to it.

    char * csvFile = "sweep.csv";

    FILE * csv = fopen(csvFile, "w");
    fprintf(csv, "");
    fclose(csv);

    csv = fopen(csvFile, "a");

    double sampleTime = 0;
    double freq = INITIAL_FREQ;
    double freq_increment = ((double)(FINAL_FREQ - INITIAL_FREQ) / (double)qty_samples);

    for (int k = 0; k < qty_samples; k++) {

        int result = SAMPLE_MAX_VALUE * sin(2 * 3.14 * freq * sampleTime / 1000000);

        unsigned int processedResult = (result >= 0) ? result : getTwosComplement(abs(result));

        byte bytes[3];
        byte * bptr = (byte *)&processedResult;
        
        for (int m = 0; m < 3; m++) {
            bytes[m] = *bptr++;
        }

        byte * kptr = (byte *)&k;
        byte k0 = *kptr++;
        byte k1 = *kptr++;
        byte k2 = *kptr++;
        byte k3 = *kptr;

        fprintf(fp, ":03%04X00%02X%02X%02X%02X\n", k, bytes[2], bytes[1], bytes[0], computeChecksum(3 + k0 + k1 + k2 + k3 + bytes[2] + bytes[1] + bytes[0]));

        sampleTime += samplingPeriodMicroseconds;

        fprintf(csv, "%d, %d\n", k, result);

        freq += freq_increment;
        //printf("%f\tincrement=%f\n", freq, freq_increment);
    }

    fprintf(fp, ":00000001FF");

    fclose(fp);
    fclose(csv);

    printf("\n\nWrote file %s successfully.\n\n", filename);
}